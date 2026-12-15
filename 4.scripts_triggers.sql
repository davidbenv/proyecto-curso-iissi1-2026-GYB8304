-- Script de creación de triggers

DELIMITER //

-- ============================================================
-- USUARIOS
-- ============================================================

-- RI-001: La fecha de nacimiento no puede ser futura
CREATE OR REPLACE TRIGGER usuario_fecha_nacimiento BEFORE INSERT ON Usuarios
FOR EACH ROW
BEGIN
    IF NEW.fechaNacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RI-001: La fecha de nacimiento no puede ser futura.';
    END IF;
END//

-- RI-001: Lo mismo al modificar un usuario
CREATE OR REPLACE TRIGGER usuario_fecha_nacimiento_update BEFORE UPDATE ON Usuarios
FOR EACH ROW
BEGIN
    IF NEW.fechaNacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RI-001: La fecha de nacimiento no puede ser futura.';
    END IF;
END//


-- ============================================================
-- SALAS Y BUTACAS
-- ============================================================

-- RN-006: Una sala no puede tener más butacas que su capacidad
CREATE OR REPLACE TRIGGER aforo_sala_butacas BEFORE INSERT ON Butacas
FOR EACH ROW
BEGIN
    DECLARE capacidadSala INT;
    DECLARE numeroButacas INT;

    SELECT capacidad INTO capacidadSala
    FROM Salas WHERE id = NEW.salaId;

    SELECT COUNT(*) INTO numeroButacas
    FROM Butacas WHERE salaId = NEW.salaId;

    IF numeroButacas >= capacidadSala THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-006: La sala ya tiene tantas butacas como su capacidad.';
    END IF;
END//

-- RN-006: No se puede bajar la capacidad de una sala por debajo de sus butacas
CREATE OR REPLACE TRIGGER aforo_sala_capacidad BEFORE UPDATE ON Salas
FOR EACH ROW
BEGIN
    DECLARE numeroButacas INT;

    SELECT COUNT(*) INTO numeroButacas
    FROM Butacas WHERE salaId = NEW.id;

    IF NEW.capacidad < numeroButacas THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-006: La capacidad no puede ser menor que el número de butacas.';
    END IF;
END//


-- ============================================================
-- SESIONES
-- ============================================================

-- RN-001 y RN-002: Comprobaciones al añadir una sesión (RF-02)
CREATE OR REPLACE TRIGGER validar_nueva_sesion BEFORE INSERT ON Sesiones
FOR EACH ROW
BEGIN
    CALL validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, 0);
END//

-- RN-001 y RN-002: Comprobaciones al modificar una sesión.
-- Además no se deja modificar una sesión con reservas activas, para no dejar
-- reservas con butacas de otra sala o con otro horario.
CREATE OR REPLACE TRIGGER validar_modificacion_sesion BEFORE UPDATE ON Sesiones
FOR EACH ROW
BEGIN
    DECLARE reservasActivas INT;

    SELECT COUNT(*) INTO reservasActivas
    FROM Reservas
    WHERE sesionId = OLD.id
    AND estado IN ('PENDIENTE', 'PAGADA');

    IF reservasActivas > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La sesión tiene reservas pendientes o pagadas y no se puede modificar.';
    END IF;

    CALL validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, OLD.id);
END//

-- RN-007: No se puede eliminar una sesión con reservas pendientes o pagadas (RF-03)
CREATE OR REPLACE TRIGGER sesion_con_reservas_activas BEFORE DELETE ON Sesiones
FOR EACH ROW
BEGIN
    DECLARE reservasActivas INT;

    SELECT COUNT(*) INTO reservasActivas
    FROM Reservas
    WHERE sesionId = OLD.id
    AND estado IN ('PENDIENTE', 'PAGADA');

    IF reservasActivas > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-007: La sesión tiene reservas pendientes o pagadas.';
    END IF;
END//


-- ============================================================
-- RESERVAS
-- ============================================================

-- RF-08 y RN-009: Comprobaciones al crear una reserva
--   - solo puede hacerla un espectador
--   - la sesión no puede haber empezado
--   - la reserva empieza siempre como Pendiente y con la fecha actual
CREATE OR REPLACE TRIGGER validar_nueva_reserva BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
    DECLARE rolUsuario VARCHAR(20);
    DECLARE inicioSesion DATETIME;

    SELECT rol INTO rolUsuario
    FROM Usuarios WHERE id = NEW.usuarioId;

    IF rolUsuario <> 'ESPECTADOR' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: Solo los espectadores pueden hacer reservas.';
    END IF;

    SELECT fechaHora INTO inicioSesion
    FROM Sesiones WHERE id = NEW.sesionId;

    IF inicioSesion <= NOW() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-009: Solo se puede reservar en sesiones que no han empezado.';
    END IF;

    SET NEW.estado = 'PENDIENTE';
    SET NEW.fechaCompra = NOW();
END//

-- RF-08, RF-09 y RN-003: Comprobaciones al modificar una reserva
--   - solo se puede cambiar el estado
--   - una reserva cancelada no se puede modificar
--   - una reserva pagada no puede volver a pendiente
--   - para cancelar deben faltar al menos 2 horas para la sesión (RN-003)
CREATE OR REPLACE TRIGGER validar_cambio_estado_reserva BEFORE UPDATE ON Reservas
FOR EACH ROW
BEGIN
    DECLARE inicioSesion DATETIME;

    IF NEW.codigo <> OLD.codigo OR NEW.usuarioId <> OLD.usuarioId
       OR NEW.sesionId <> OLD.sesionId OR NEW.fechaCompra <> OLD.fechaCompra THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RI-007: De una reserva solo se puede modificar el estado.';
    END IF;

    IF OLD.estado = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-09: La reserva está cancelada y no se puede modificar.';
    END IF;

    IF OLD.estado = 'PAGADA' AND NEW.estado = 'PENDIENTE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: Una reserva pagada no puede volver a pendiente.';
    END IF;

    IF NEW.estado = 'CANCELADA' THEN
        SELECT fechaHora INTO inicioSesion
        FROM Sesiones WHERE id = OLD.sesionId;

        IF NOW() > DATE_SUB(inicioSesion, INTERVAL 2 HOUR) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN-003: Solo se puede cancelar con 2 horas de antelación.';
        END IF;
    END IF;
END//


-- ============================================================
-- BUTACAS DE LAS RESERVAS
-- ============================================================

-- RN-009: Comprobaciones al añadir una butaca a una reserva
--   - la reserva tiene que estar pendiente
--   - la butaca tiene que ser de la sala de la sesión
--   - la butaca no puede estar en otra reserva no cancelada de la misma sesión
CREATE OR REPLACE TRIGGER validar_butaca_reserva BEFORE INSERT ON ReservaButacas
FOR EACH ROW
BEGIN
    DECLARE sesionReserva INT;
    DECLARE estadoReserva VARCHAR(20);
    DECLARE salaSesion INT;
    DECLARE salaButaca INT;
    DECLARE butacaOcupada INT;

    SELECT r.sesionId, r.estado, s.salaId INTO sesionReserva, estadoReserva, salaSesion
    FROM Reservas r
    JOIN Sesiones s ON r.sesionId = s.id
    WHERE r.id = NEW.reservaId;

    IF estadoReserva <> 'PENDIENTE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: Solo se pueden añadir butacas a reservas pendientes.';
    END IF;

    SELECT salaId INTO salaButaca
    FROM Butacas WHERE id = NEW.butacaId;

    IF salaButaca <> salaSesion THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-009: La butaca no es de la sala de la sesión.';
    END IF;

    SELECT COUNT(*) INTO butacaOcupada
    FROM ReservaButacas rb
    JOIN Reservas r ON rb.reservaId = r.id
    WHERE r.sesionId = sesionReserva
    AND rb.butacaId = NEW.butacaId
    AND r.estado <> 'CANCELADA';

    IF butacaOcupada > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-009: La butaca ya está reservada para esta sesión.';
    END IF;
END//

-- RI-007: Las butacas de una reserva no se cambian (hay que cancelar y reservar otra vez)
CREATE OR REPLACE TRIGGER butacas_reserva_inmutables BEFORE UPDATE ON ReservaButacas
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'RI-007: Las butacas de una reserva no se pueden modificar.';
END//

-- RI-007: No se pueden quitar butacas de una reserva activa
CREATE OR REPLACE TRIGGER reserva_sin_butacas BEFORE DELETE ON ReservaButacas
FOR EACH ROW
BEGIN
    DECLARE estadoReserva VARCHAR(20);

    SELECT estado INTO estadoReserva
    FROM Reservas WHERE id = OLD.reservaId;

    IF estadoReserva <> 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RI-007: No se pueden quitar butacas de una reserva activa.';
    END IF;
END//


-- ============================================================
-- VALORACIONES
-- ============================================================

-- RI-008 y RF-14: Solo los espectadores pueden valorar películas
CREATE OR REPLACE TRIGGER valoracion_solo_espectadores BEFORE INSERT ON Valoraciones
FOR EACH ROW
BEGIN
    DECLARE rolUsuario VARCHAR(20);

    SELECT rol INTO rolUsuario
    FROM Usuarios WHERE id = NEW.usuarioId;

    IF rolUsuario <> 'ESPECTADOR' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-14: Solo los espectadores pueden valorar películas.';
    END IF;
END//

DELIMITER ;
