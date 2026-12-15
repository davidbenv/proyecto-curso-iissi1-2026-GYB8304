DELIMITER //

-- Requisitos de información

-- RI-001: Restricción de fecha de nacimiento no futura en Usuarios
CREATE OR REPLACE TRIGGER usuario_fecha_nacimiento BEFORE INSERT ON Usuarios
FOR EACH ROW
BEGIN
    IF NEW.fechaNacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La fecha de nacimiento no puede ser futura.';
    END IF;
END //

-- RI-001: Jerarquía disjunta, un espectador no puede ser también administrador
CREATE OR REPLACE TRIGGER espectador_no_administrador BEFORE INSERT ON Espectadores
FOR EACH ROW
BEGIN
    DECLARE esAdministrador INT;

    SELECT COUNT(*) INTO esAdministrador
    FROM Administradores WHERE usuarioId = NEW.usuarioId;

    IF esAdministrador > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El usuario ya es administrador y no puede ser espectador.';
    END IF;
END //

-- RI-001: Jerarquía disjunta, un administrador no puede ser también espectador
CREATE OR REPLACE TRIGGER administrador_no_espectador BEFORE INSERT ON Administradores
FOR EACH ROW
BEGIN
    DECLARE esEspectador INT;

    SELECT COUNT(*) INTO esEspectador
    FROM Espectadores WHERE usuarioId = NEW.usuarioId;

    IF esEspectador > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El usuario ya es espectador y no puede ser administrador.';
    END IF;
END //

-- RI-007: Restricción de no quitar butacas de una reserva pendiente o pagada
CREATE OR REPLACE TRIGGER reserva_sin_butacas BEFORE DELETE ON ReservaButacas
FOR EACH ROW
BEGIN
    DECLARE estadoReserva VARCHAR(20);

    SELECT estado INTO estadoReserva
    FROM Reservas WHERE id = OLD.reservaId;

    IF estadoReserva <> 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No se pueden quitar butacas de una reserva pendiente o pagada.';
    END IF;
END //

-- Reglas de negocio

-- RN-001 y RN-002: Restricciones al añadir una sesión
CREATE OR REPLACE TRIGGER validar_nueva_sesion BEFORE INSERT ON Sesiones
FOR EACH ROW
BEGIN
    CALL validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, 0);
END //

-- RN-001 y RN-002: Restricciones al modificar una sesión
-- (tampoco se deja modificar una sesión con reservas pendientes o pagadas)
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
END //

-- RN-003: Restricciones en el cambio de estado de una reserva
--   - una reserva cancelada no se puede modificar
--   - una reserva pagada no puede volver a pendiente
--   - para cancelar deben faltar al menos 2 horas para la sesión
CREATE OR REPLACE TRIGGER validar_cambio_estado_reserva BEFORE UPDATE ON Reservas
FOR EACH ROW
BEGIN
    DECLARE inicioSesion DATETIME;

    IF OLD.estado = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La reserva está cancelada y no se puede modificar.';
    END IF;

    IF OLD.estado = 'PAGADA' AND NEW.estado = 'PENDIENTE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Una reserva pagada no puede volver a pendiente.';
    END IF;

    IF NEW.estado = 'CANCELADA' THEN
        SELECT fechaHora INTO inicioSesion
        FROM Sesiones WHERE id = OLD.sesionId;

        IF NOW() > DATE_SUB(inicioSesion, INTERVAL 2 HOUR) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo se puede cancelar con 2 horas de antelación (RN-003).';
        END IF;
    END IF;
END //

-- RN-006: Restricción de aforo, una sala no puede tener más butacas que su capacidad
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
        SET MESSAGE_TEXT = 'La sala ya tiene tantas butacas como su capacidad (RN-006).';
    END IF;
END //

-- RN-006: Restricción de aforo al modificar la capacidad de una sala
CREATE OR REPLACE TRIGGER aforo_sala_capacidad BEFORE UPDATE ON Salas
FOR EACH ROW
BEGIN
    DECLARE numeroButacas INT;

    SELECT COUNT(*) INTO numeroButacas
    FROM Butacas WHERE salaId = NEW.id;

    IF NEW.capacidad < numeroButacas THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La capacidad no puede ser menor que el número de butacas (RN-006).';
    END IF;
END //

-- RN-007: Restricción de no eliminar sesiones con reservas pendientes o pagadas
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
        SET MESSAGE_TEXT = 'La sesión tiene reservas pendientes o pagadas (RN-007).';
    END IF;
END //

-- RN-009: Restricción de reservar solo en sesiones que no han empezado
-- (además la reserva empieza siempre como PENDIENTE)
CREATE OR REPLACE TRIGGER validar_nueva_reserva BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
    DECLARE inicioSesion DATETIME;

    SELECT fechaHora INTO inicioSesion
    FROM Sesiones WHERE id = NEW.sesionId;

    IF inicioSesion <= NOW() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Solo se puede reservar en sesiones que no han empezado (RN-009).';
    END IF;

    SET NEW.estado = 'PENDIENTE';
END //

-- RN-009: Restricciones al añadir una butaca a una reserva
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
        SET MESSAGE_TEXT = 'Solo se pueden añadir butacas a reservas pendientes.';
    END IF;

    SELECT salaId INTO salaButaca
    FROM Butacas WHERE id = NEW.butacaId;

    IF salaButaca <> salaSesion THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La butaca no es de la sala de la sesión (RN-009).';
    END IF;

    SELECT COUNT(*) INTO butacaOcupada
    FROM ReservaButacas rb
    JOIN Reservas r ON rb.reservaId = r.id
    WHERE r.sesionId = sesionReserva
    AND rb.butacaId = NEW.butacaId
    AND r.estado <> 'CANCELADA';

    IF butacaOcupada > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La butaca ya está reservada para esta sesión (RN-009).';
    END IF;
END //

DELIMITER ;
