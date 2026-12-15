-- =============================================================
-- 4. SCRIPT DE TRIGGERS
-- =============================================================

USE cine;

DROP TRIGGER IF EXISTS trg_usuarios_bi;
DROP TRIGGER IF EXISTS trg_usuarios_bu;
DROP TRIGGER IF EXISTS trg_butacas_bi;
DROP TRIGGER IF EXISTS trg_salas_bu;
DROP TRIGGER IF EXISTS trg_sesiones_bi;
DROP TRIGGER IF EXISTS trg_sesiones_bu;
DROP TRIGGER IF EXISTS trg_sesiones_bd;
DROP TRIGGER IF EXISTS trg_reservas_bi;
DROP TRIGGER IF EXISTS trg_reservas_bu;
DROP TRIGGER IF EXISTS trg_reservabutacas_bi;
DROP TRIGGER IF EXISTS trg_reservabutacas_bu;
DROP TRIGGER IF EXISTS trg_reservabutacas_bd;
DROP TRIGGER IF EXISTS trg_valoraciones_bi;

DELIMITER //

-- -------------------------------------------------------------
-- USUARIOS
-- -------------------------------------------------------------

-- RI-001: la fecha de nacimiento no puede ser futura
CREATE TRIGGER trg_usuarios_bi BEFORE INSERT ON Usuarios
FOR EACH ROW
BEGIN
  IF NEW.fechaNacimiento > CURDATE() THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RI-001: la fecha de nacimiento no puede ser futura';
  END IF;
END//

-- RI-001: lo mismo al modificar un usuario
CREATE TRIGGER trg_usuarios_bu BEFORE UPDATE ON Usuarios
FOR EACH ROW
BEGIN
  IF NEW.fechaNacimiento > CURDATE() THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RI-001: la fecha de nacimiento no puede ser futura';
  END IF;
END//


-- -------------------------------------------------------------
-- SALAS Y BUTACAS
-- -------------------------------------------------------------

-- RN-006: una sala no puede tener más butacas que su capacidad
CREATE TRIGGER trg_butacas_bi BEFORE INSERT ON Butacas
FOR EACH ROW
BEGIN
  DECLARE v_capacidad INT;
  DECLARE v_numButacas INT;

  SELECT capacidad INTO v_capacidad FROM Salas WHERE id = NEW.salaId;
  SELECT COUNT(*) INTO v_numButacas FROM Butacas WHERE salaId = NEW.salaId;

  IF v_numButacas >= v_capacidad THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-006: la sala ya tiene tantas butacas como su capacidad';
  END IF;
END//

-- RN-006: no se puede bajar la capacidad por debajo de las butacas que ya tiene
CREATE TRIGGER trg_salas_bu BEFORE UPDATE ON Salas
FOR EACH ROW
BEGIN
  DECLARE v_numButacas INT;

  SELECT COUNT(*) INTO v_numButacas FROM Butacas WHERE salaId = NEW.id;

  IF NEW.capacidad < v_numButacas THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-006: la capacidad no puede ser menor que el número de butacas';
  END IF;
END//


-- -------------------------------------------------------------
-- SESIONES
-- -------------------------------------------------------------

-- RN-001 y RN-002 al añadir una sesión (RF-02)
CREATE TRIGGER trg_sesiones_bi BEFORE INSERT ON Sesiones
FOR EACH ROW
BEGIN
  CALL sp_validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, 0);
END//

-- RN-001 y RN-002 al modificar una sesión.
-- Además no se deja modificar una sesión con reservas activas, para no
-- dejar reservas con butacas de otra sala o con otro horario.
CREATE TRIGGER trg_sesiones_bu BEFORE UPDATE ON Sesiones
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT * FROM Reservas
              WHERE sesionId = OLD.id
                AND estado IN ('Pendiente', 'Pagada')) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La sesión tiene reservas pendientes o pagadas y no se puede modificar';
  END IF;

  CALL sp_validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, OLD.id);
END//

-- RN-007: no se puede eliminar una sesión con reservas pendientes o pagadas (RF-03)
CREATE TRIGGER trg_sesiones_bd BEFORE DELETE ON Sesiones
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT * FROM Reservas
              WHERE sesionId = OLD.id
                AND estado IN ('Pendiente', 'Pagada')) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-007: la sesión tiene reservas pendientes o pagadas';
  END IF;
END//


-- -------------------------------------------------------------
-- RESERVAS
-- -------------------------------------------------------------

-- RF-08 y RN-009: al crear una reserva
--   - solo puede hacerla un espectador
--   - la sesión no puede haber empezado
--   - la reserva empieza siempre como Pendiente y con la fecha actual
CREATE TRIGGER trg_reservas_bi BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
  DECLARE v_rol VARCHAR(20);
  DECLARE v_inicio DATETIME;

  SELECT rol INTO v_rol FROM Usuarios WHERE id = NEW.usuarioId;
  IF v_rol <> 'ESPECTADOR' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: solo los espectadores pueden hacer reservas';
  END IF;

  SELECT fechaHora INTO v_inicio FROM Sesiones WHERE id = NEW.sesionId;
  IF v_inicio <= NOW() THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-009: solo se puede reservar en sesiones que no han empezado';
  END IF;

  SET NEW.estado = 'Pendiente';
  SET NEW.fechaCompra = NOW();
END//

-- RF-08, RF-09 y RN-003: al modificar una reserva
--   - solo se puede cambiar el estado
--   - una reserva cancelada no se puede modificar
--   - una reserva pagada no puede volver a pendiente
--   - para cancelar deben faltar al menos 2 horas para la sesión (RN-003)
CREATE TRIGGER trg_reservas_bu BEFORE UPDATE ON Reservas
FOR EACH ROW
BEGIN
  DECLARE v_inicio DATETIME;

  IF NEW.codigo <> OLD.codigo OR NEW.usuarioId <> OLD.usuarioId
     OR NEW.sesionId <> OLD.sesionId OR NEW.fechaCompra <> OLD.fechaCompra THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RI-007: de una reserva solo se puede modificar el estado';
  END IF;

  IF OLD.estado = 'Cancelada' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-09: la reserva está cancelada y no se puede modificar';
  END IF;

  IF OLD.estado = 'Pagada' AND NEW.estado = 'Pendiente' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: una reserva pagada no puede volver a pendiente';
  END IF;

  IF NEW.estado = 'Cancelada' THEN
    SELECT fechaHora INTO v_inicio FROM Sesiones WHERE id = OLD.sesionId;
    IF NOW() > v_inicio - INTERVAL 2 HOUR THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-003: solo se puede cancelar con 2 horas de antelación';
    END IF;
  END IF;
END//


-- -------------------------------------------------------------
-- BUTACAS DE LAS RESERVAS
-- -------------------------------------------------------------

-- RN-009: al añadir una butaca a una reserva
--   - la reserva tiene que estar pendiente
--   - la butaca tiene que ser de la sala de la sesión
--   - la butaca no puede estar en otra reserva no cancelada de la misma sesión
CREATE TRIGGER trg_reservabutacas_bi BEFORE INSERT ON ReservaButacas
FOR EACH ROW
BEGIN
  DECLARE v_sesionId INT UNSIGNED;
  DECLARE v_estado VARCHAR(10);
  DECLARE v_salaSesion INT UNSIGNED;
  DECLARE v_salaButaca INT UNSIGNED;

  SELECT r.sesionId, r.estado, s.salaId INTO v_sesionId, v_estado, v_salaSesion
    FROM Reservas r
    JOIN Sesiones s ON s.id = r.sesionId
   WHERE r.id = NEW.reservaId;

  IF v_estado <> 'Pendiente' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: solo se pueden añadir butacas a reservas pendientes';
  END IF;

  SELECT salaId INTO v_salaButaca FROM Butacas WHERE id = NEW.butacaId;
  IF v_salaButaca <> v_salaSesion THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-009: la butaca no es de la sala de la sesión';
  END IF;

  IF EXISTS (SELECT * FROM ReservaButacas rb
               JOIN Reservas r ON r.id = rb.reservaId
              WHERE r.sesionId = v_sesionId
                AND rb.butacaId = NEW.butacaId
                AND r.estado <> 'Cancelada') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-009: la butaca ya está reservada para esta sesión';
  END IF;
END//

-- RI-007: las butacas de una reserva no se cambian (hay que cancelar y reservar otra vez)
CREATE TRIGGER trg_reservabutacas_bu BEFORE UPDATE ON ReservaButacas
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'RI-007: las butacas de una reserva no se pueden modificar';
END//

-- RI-007: una reserva activa debe tener al menos una butaca
CREATE TRIGGER trg_reservabutacas_bd BEFORE DELETE ON ReservaButacas
FOR EACH ROW
BEGIN
  DECLARE v_estado VARCHAR(10);

  SELECT estado INTO v_estado FROM Reservas WHERE id = OLD.reservaId;
  IF v_estado <> 'Cancelada' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RI-007: no se pueden quitar butacas de una reserva activa';
  END IF;
END//


-- -------------------------------------------------------------
-- VALORACIONES
-- -------------------------------------------------------------

-- RI-008 y RF-14: solo los espectadores pueden valorar películas
CREATE TRIGGER trg_valoraciones_bi BEFORE INSERT ON Valoraciones
FOR EACH ROW
BEGIN
  DECLARE v_rol VARCHAR(20);

  SELECT rol INTO v_rol FROM Usuarios WHERE id = NEW.usuarioId;
  IF v_rol <> 'ESPECTADOR' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-14: solo los espectadores pueden valorar películas';
  END IF;
END//

DELIMITER ;
