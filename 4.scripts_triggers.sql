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

-- RI-01: la fecha de nacimiento no puede ser futura
CREATE TRIGGER trg_usuarios_bi BEFORE INSERT ON Usuarios
FOR EACH ROW
BEGIN
  IF NEW.fechaNacimiento > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-01: la fecha de nacimiento no puede ser futura';
  END IF;
END//

CREATE TRIGGER trg_usuarios_bu BEFORE UPDATE ON Usuarios
FOR EACH ROW
BEGIN
  IF NEW.fechaNacimiento > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-01: la fecha de nacimiento no puede ser futura';
  END IF;
END//

-- RN-06 (aforo): una sala no puede tener más butacas que su capacidad
CREATE TRIGGER trg_butacas_bi BEFORE INSERT ON Butacas
FOR EACH ROW
BEGIN
  DECLARE v_cap INT;
  DECLARE v_n   INT;
  SELECT capacidad INTO v_cap FROM Salas WHERE id = NEW.salaId;
  SELECT COUNT(*)  INTO v_n   FROM Butacas WHERE salaId = NEW.salaId;
  IF v_n >= v_cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-06: la sala ya tiene tantas butacas como su capacidad';
  END IF;
END//

CREATE TRIGGER trg_salas_bu BEFORE UPDATE ON Salas
FOR EACH ROW
BEGIN
  DECLARE v_n INT;
  SELECT COUNT(*) INTO v_n FROM Butacas WHERE salaId = NEW.id;
  IF NEW.capacidad < v_n THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-06: la capacidad no puede ser menor que el número de butacas';
  END IF;
END//

-- RN-01 y RN-02 al crear sesiones
CREATE TRIGGER trg_sesiones_bi BEFORE INSERT ON Sesiones
FOR EACH ROW
BEGIN
  CALL sp_validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, NULL);
END//

-- RF-06: no modificar una sesión con reservas Pendientes o Pagadas;
-- si cambian película, sala u hora se revalidan RN-01 y RN-02
CREATE TRIGGER trg_sesiones_bu BEFORE UPDATE ON Sesiones
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM Reservas
              WHERE sesionId = OLD.id AND estado IN ('Pendiente','Pagada')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la sesión tiene reservas Pendientes o Pagadas y no se puede modificar';
  END IF;

  IF NOT (NEW.fechaHora <=> OLD.fechaHora AND NEW.salaId <=> OLD.salaId
          AND NEW.peliculaId <=> OLD.peliculaId) THEN
    CALL sp_validar_sesion(NEW.salaId, NEW.peliculaId, NEW.fechaHora, OLD.id);
  END IF;
END//

CREATE TRIGGER trg_sesiones_bd BEFORE DELETE ON Sesiones
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM Reservas
              WHERE sesionId = OLD.id AND estado IN ('Pendiente','Pagada')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la sesión tiene reservas Pendientes o Pagadas y no se puede eliminar';
  END IF;
END//

-- RF-02: alta de reserva (solo espectadores, sesión futura, estado
-- inicial Pendiente y fecha de compra actual)
CREATE TRIGGER trg_reservas_bi BEFORE INSERT ON Reservas
FOR EACH ROW
BEGIN
  DECLARE v_rol ENUM('ESPECTADOR','ADMINISTRADOR');
  DECLARE v_inicio DATETIME;

  SELECT rol INTO v_rol FROM Usuarios WHERE id = NEW.usuarioId;
  IF v_rol IS NULL OR v_rol <> 'ESPECTADOR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: solo un espectador puede realizar reservas';
  END IF;

  SELECT fechaHora INTO v_inicio FROM Sesiones WHERE id = NEW.sesionId;
  IF v_inicio IS NULL OR v_inicio <= NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: solo se puede reservar en sesiones futuras';
  END IF;

  SET NEW.estado = 'Pendiente';
  SET NEW.fechaCompra = NOW();
END//

-- RF-03, RF-04, RN-03: transiciones de estado de la reserva
--   Pendiente -> Pagada | Cancelada ;  Pagada -> Cancelada
--   Cancelar exige >= 2 horas de antelación (2 h exactas se permite)
CREATE TRIGGER trg_reservas_bu BEFORE UPDATE ON Reservas
FOR EACH ROW
BEGIN
  DECLARE v_inicio DATETIME;

  IF NOT (NEW.usuarioId <=> OLD.usuarioId AND NEW.sesionId <=> OLD.sesionId
          AND NEW.codigo <=> OLD.codigo AND NEW.fechaCompra <=> OLD.fechaCompra) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-07: solo se puede modificar el estado de una reserva';
  END IF;

  IF NEW.estado <> OLD.estado THEN
    IF OLD.estado = 'Cancelada' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-03: la reserva ya figura como Cancelada';
    END IF;

    IF NEW.estado = 'Pagada' AND OLD.estado <> 'Pendiente' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-04: solo se puede pagar una reserva Pendiente';
    END IF;

    IF NEW.estado = 'Pendiente' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-07: una reserva no puede volver a Pendiente';
    END IF;

    IF NEW.estado = 'Cancelada' THEN
      SELECT fechaHora INTO v_inicio FROM Sesiones WHERE id = OLD.sesionId;
      IF TIMESTAMPDIFF(MINUTE, NOW(), v_inicio) < 120 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-03: solo se puede cancelar con 2 horas o más de antelación';
      END IF;
    END IF;
  ELSE
    IF OLD.estado = 'Cancelada' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-03: la reserva ya figura como Cancelada';
    END IF;
    IF OLD.estado = 'Pagada' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-04: la reserva ya figura como Pagada';
    END IF;
  END IF;
END//

-- RF-02: butacas de una reserva: de la sala de la sesión y no ocupadas
-- por otra reserva no cancelada de esa misma sesión
CREATE TRIGGER trg_reservabutacas_bi BEFORE INSERT ON ReservaButacas
FOR EACH ROW
BEGIN
  DECLARE v_sesion INT UNSIGNED;
  DECLARE v_estado VARCHAR(10);
  DECLARE v_sala_sesion INT UNSIGNED;
  DECLARE v_sala_butaca INT UNSIGNED;

  SELECT r.sesionId, r.estado, s.salaId
    INTO v_sesion, v_estado, v_sala_sesion
    FROM Reservas r JOIN Sesiones s ON s.id = r.sesionId
   WHERE r.id = NEW.reservaId;

  IF v_estado <> 'Pendiente' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: solo se añaden butacas a reservas Pendientes';
  END IF;

  SELECT salaId INTO v_sala_butaca FROM Butacas WHERE id = NEW.butacaId;
  IF v_sala_butaca IS NULL OR v_sala_butaca <> v_sala_sesion THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: la butaca no pertenece a la sala de la sesión';
  END IF;

  IF EXISTS (SELECT 1
               FROM ReservaButacas rb JOIN Reservas r ON r.id = rb.reservaId
              WHERE r.sesionId = v_sesion
                AND rb.butacaId = NEW.butacaId
                AND r.estado <> 'Cancelada') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: la butaca ya está reservada para esa sesión';
  END IF;
END//

CREATE TRIGGER trg_reservabutacas_bu BEFORE UPDATE ON ReservaButacas
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-07: las butacas de una reserva no se modifican; cancele y reserve de nuevo';
END//

-- Una reserva activa debe conservar al menos una butaca
CREATE TRIGGER trg_reservabutacas_bd BEFORE DELETE ON ReservaButacas
FOR EACH ROW
BEGIN
  DECLARE v_estado VARCHAR(10);
  SELECT estado INTO v_estado FROM Reservas WHERE id = OLD.reservaId;
  IF v_estado <> 'Cancelada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-07: una reserva activa no puede quedarse sin butacas';
  END IF;
END//

-- RF-05: solo los espectadores valoran películas
-- (RN-05 y "una valoración por espectador y película" son declarativas)
CREATE TRIGGER trg_valoraciones_bi BEFORE INSERT ON Valoraciones
FOR EACH ROW
BEGIN
  DECLARE v_rol ENUM('ESPECTADOR','ADMINISTRADOR');
  SELECT rol INTO v_rol FROM Usuarios WHERE id = NEW.usuarioId;
  IF v_rol IS NULL OR v_rol <> 'ESPECTADOR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-05: solo un espectador puede valorar películas';
  END IF;
END//

DELIMITER ;
