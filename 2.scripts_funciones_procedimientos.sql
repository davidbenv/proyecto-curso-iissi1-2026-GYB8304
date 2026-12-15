-- =============================================================
-- 2. SCRIPT DE FUNCIONES Y PROCEDIMIENTOS
-- =============================================================

USE cine;

DROP FUNCTION IF EXISTS fn_butacas_disponibles;
DROP FUNCTION IF EXISTS fn_precio_reserva;
DROP FUNCTION IF EXISTS fn_nota_media;
DROP PROCEDURE IF EXISTS sp_validar_sesion;
DROP PROCEDURE IF EXISTS sp_crear_sesion;
DROP PROCEDURE IF EXISTS sp_eliminar_sesion;
DROP PROCEDURE IF EXISTS sp_crear_pelicula;
DROP PROCEDURE IF EXISTS sp_eliminar_pelicula;
DROP PROCEDURE IF EXISTS sp_crear_reserva;
DROP PROCEDURE IF EXISTS sp_anadir_butaca_reserva;
DROP PROCEDURE IF EXISTS sp_pagar_reserva;
DROP PROCEDURE IF EXISTS sp_cancelar_reserva;
DROP PROCEDURE IF EXISTS sp_crear_sala;
DROP PROCEDURE IF EXISTS sp_eliminar_sala;
DROP PROCEDURE IF EXISTS sp_crear_valoracion;
DROP PROCEDURE IF EXISTS sp_eliminar_valoracion;

DELIMITER //

-- -------------------------------------------------------------
-- FUNCIONES (atributos derivados del modelo conceptual)
-- -------------------------------------------------------------

-- RI-006: Sesion./butacasDisponibles
-- Butacas de la sala menos las que están en reservas no canceladas de la sesión
CREATE FUNCTION fn_butacas_disponibles(p_sesionId INT UNSIGNED) RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_total INT;
  DECLARE v_ocupadas INT;

  SELECT COUNT(*) INTO v_total
    FROM Butacas b
    JOIN Sesiones s ON s.salaId = b.salaId
   WHERE s.id = p_sesionId;

  SELECT COUNT(*) INTO v_ocupadas
    FROM ReservaButacas rb
    JOIN Reservas r ON r.id = rb.reservaId
   WHERE r.sesionId = p_sesionId
     AND r.estado <> 'Cancelada';

  RETURN v_total - v_ocupadas;
END//

-- RI-007 y RN-004: Reserva./precio
-- Precio de la sesión por número de butacas, con un 10 % de descuento si son 4 o más
CREATE FUNCTION fn_precio_reserva(p_reservaId INT UNSIGNED) RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
  DECLARE v_numButacas INT;
  DECLARE v_precioSesion DECIMAL(6,2);
  DECLARE v_total DECIMAL(8,2);

  SELECT COUNT(*) INTO v_numButacas
    FROM ReservaButacas
   WHERE reservaId = p_reservaId;

  SELECT s.precio INTO v_precioSesion
    FROM Reservas r
    JOIN Sesiones s ON s.id = r.sesionId
   WHERE r.id = p_reservaId;

  SET v_total = v_numButacas * v_precioSesion;

  -- RN-004: descuento por reserva de grupo
  IF v_numButacas >= 4 THEN
    SET v_total = v_total * 0.90;
  END IF;

  RETURN v_total;
END//

-- RI-002: Pelicula./notaMedia
-- Media de las puntuaciones (devuelve NULL si la película no tiene valoraciones)
CREATE FUNCTION fn_nota_media(p_peliculaId INT UNSIGNED) RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
  DECLARE v_media DECIMAL(3,2);

  SELECT AVG(puntuacion) INTO v_media
    FROM Valoraciones
   WHERE peliculaId = p_peliculaId;

  RETURN v_media;
END//


-- -------------------------------------------------------------
-- GESTIÓN DE SESIONES (RF-01, RF-02, RF-03)
-- -------------------------------------------------------------

-- RN-001 y RN-002: comprobaciones de una sesión.
-- La llaman los triggers de Sesiones al insertar y al modificar.
-- p_sesionId es el id de la sesión que se modifica (0 si es nueva),
-- para que no se compare consigo misma.
CREATE PROCEDURE sp_validar_sesion(
  IN p_salaId INT UNSIGNED,
  IN p_peliculaId INT UNSIGNED,
  IN p_fechaHora DATETIME,
  IN p_sesionId INT UNSIGNED)
BEGIN
  DECLARE v_duracion INT;
  DECLARE v_fin DATETIME;
  DECLARE v_num INT;

  SELECT duracion INTO v_duracion
    FROM Peliculas
   WHERE id = p_peliculaId;

  -- RN-001: la sesión ocupa la sala desde su inicio hasta
  -- inicio + duración de la película + 15 minutos de limpieza
  SET v_fin = p_fechaHora + INTERVAL (v_duracion + 15) MINUTE;

  SELECT COUNT(*) INTO v_num
    FROM Sesiones s
    JOIN Peliculas p ON p.id = s.peliculaId
   WHERE s.salaId = p_salaId
     AND s.id <> p_sesionId
     AND s.fechaHora < v_fin
     AND p_fechaHora < s.fechaHora + INTERVAL (p.duracion + 15) MINUTE;

  IF v_num > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-001: la sala ya tiene otra sesión en ese horario';
  END IF;

  -- RN-002: como mucho 4 sesiones de la misma película en un día
  SELECT COUNT(*) INTO v_num
    FROM Sesiones
   WHERE peliculaId = p_peliculaId
     AND DATE(fechaHora) = DATE(p_fechaHora)
     AND id <> p_sesionId;

  IF v_num >= 4 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-002: la película ya tiene 4 sesiones ese día';
  END IF;
END//

-- RF-02: añadir una sesión a la cartelera
-- (RN-001 y RN-002 se comprueban en el trigger trg_sesiones_bi)
CREATE PROCEDURE sp_crear_sesion(
  IN p_peliculaId INT UNSIGNED,
  IN p_salaId INT UNSIGNED,
  IN p_fechaHora DATETIME,
  IN p_precio DECIMAL(6,2))
BEGIN
  INSERT INTO Sesiones(peliculaId, salaId, fechaHora, precio)
  VALUES (p_peliculaId, p_salaId, p_fechaHora, p_precio);
END//

-- RF-03: eliminar una sesión
-- RN-007: no se puede si tiene reservas Pendientes o Pagadas (también lo
-- comprueba trg_sesiones_bd). Las reservas canceladas se borran antes
-- porque si no la FK de Reservas no deja borrar la sesión.
CREATE PROCEDURE sp_eliminar_sesion(IN p_sesionId INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT * FROM Sesiones WHERE id = p_sesionId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-03: la sesión no existe';
  END IF;

  IF EXISTS (SELECT * FROM Reservas
              WHERE sesionId = p_sesionId
                AND estado IN ('Pendiente', 'Pagada')) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-007: la sesión tiene reservas pendientes o pagadas';
  END IF;

  DELETE FROM Reservas WHERE sesionId = p_sesionId AND estado = 'Cancelada';
  DELETE FROM Sesiones WHERE id = p_sesionId;
END//


-- -------------------------------------------------------------
-- GESTIÓN DEL CATÁLOGO (RF-04, RF-05, RF-06)
-- -------------------------------------------------------------

-- RF-05: añadir una película al catálogo.
-- Se inserta junto con un género y un artista porque una película debe
-- tener al menos uno de cada (RI-002 y RI-003). Se usa una transacción
-- para que si algo falla no se quede la película a medias.
CREATE PROCEDURE sp_crear_pelicula(
  IN p_titulo VARCHAR(150),
  IN p_argumento TEXT,
  IN p_duracion SMALLINT UNSIGNED,
  IN p_clasificacion VARCHAR(5),
  IN p_genero VARCHAR(30),
  IN p_artistaId INT UNSIGNED)
BEGIN
  DECLARE v_peliculaId INT UNSIGNED;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  INSERT INTO Peliculas(titulo, argumento, duracion, clasificacionEdad)
  VALUES (p_titulo, p_argumento, p_duracion, p_clasificacion);

  SET v_peliculaId = LAST_INSERT_ID();

  INSERT INTO PeliculasGeneros(peliculaId, genero)
  VALUES (v_peliculaId, p_genero);

  INSERT INTO Participaciones(peliculaId, artistaId)
  VALUES (v_peliculaId, p_artistaId);

  COMMIT;
END//

-- RF-06: eliminar una película del catálogo
-- RN-008: no se puede si tiene sesiones programadas
CREATE PROCEDURE sp_eliminar_pelicula(IN p_peliculaId INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT * FROM Peliculas WHERE id = p_peliculaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-06: la película no existe';
  END IF;

  IF EXISTS (SELECT * FROM Sesiones WHERE peliculaId = p_peliculaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-008: la película tiene sesiones programadas';
  END IF;

  -- Sus géneros, participaciones y valoraciones se borran en cascada
  DELETE FROM Peliculas WHERE id = p_peliculaId;
END//


-- -------------------------------------------------------------
-- GESTIÓN DE ENTRADAS (RF-07, RF-08, RF-09)
-- -------------------------------------------------------------

-- RF-08: reservar butacas de una sesión.
-- La reserva se hace en dos pasos:
--   1. sp_crear_reserva crea la reserva (Pendiente) y devuelve su id y su código
--   2. sp_anadir_butaca_reserva se llama una vez por cada butaca elegida,
--      así se pueden reservar butacas de filas distintas
-- Las comprobaciones de RN-009 las hacen los triggers trg_reservas_bi
-- y trg_reservabutacas_bi.

-- RF-08 (paso 1): crear la reserva
CREATE PROCEDURE sp_crear_reserva(
  IN p_usuarioId INT UNSIGNED,
  IN p_sesionId INT UNSIGNED,
  OUT p_reservaId INT UNSIGNED,
  OUT p_codigo VARCHAR(20))
BEGIN
  -- Código de reserva: RES- seguido del siguiente número (RES-00001, RES-00002...)
  SELECT CONCAT('RES-', LPAD(IFNULL(MAX(id), 0) + 1, 5, '0')) INTO p_codigo
    FROM Reservas;

  INSERT INTO Reservas(codigo, usuarioId, sesionId)
  VALUES (p_codigo, p_usuarioId, p_sesionId);

  SET p_reservaId = LAST_INSERT_ID();
END//

-- RF-08 (paso 2): añadir una butaca (fila y número) a la reserva
CREATE PROCEDURE sp_anadir_butaca_reserva(
  IN p_reservaId INT UNSIGNED,
  IN p_fila TINYINT UNSIGNED,
  IN p_numero TINYINT UNSIGNED)
BEGIN
  DECLARE v_butacaId INT UNSIGNED;

  -- Buscamos la butaca en la sala de la sesión de la reserva
  SELECT b.id INTO v_butacaId
    FROM Reservas r
    JOIN Sesiones s ON s.id = r.sesionId
    JOIN Butacas b ON b.salaId = s.salaId
   WHERE r.id = p_reservaId
     AND b.fila = p_fila
     AND b.numero = p_numero;

  IF v_butacaId IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: la butaca no existe en la sala de la sesión';
  END IF;

  INSERT INTO ReservaButacas(reservaId, butacaId)
  VALUES (p_reservaId, v_butacaId);
END//

-- RF-08: pagar una reserva (pasa de Pendiente a Pagada)
CREATE PROCEDURE sp_pagar_reserva(IN p_reservaId INT UNSIGNED)
BEGIN
  DECLARE v_estado VARCHAR(10);

  SELECT estado INTO v_estado FROM Reservas WHERE id = p_reservaId;

  IF v_estado IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: la reserva no existe';
  END IF;

  IF v_estado <> 'Pendiente' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: solo se pueden pagar reservas pendientes';
  END IF;

  -- RI-007: una reserva incluye al menos una butaca
  IF NOT EXISTS (SELECT * FROM ReservaButacas WHERE reservaId = p_reservaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: la reserva no tiene ninguna butaca';
  END IF;

  UPDATE Reservas SET estado = 'Pagada' WHERE id = p_reservaId;
END//

-- RF-09: cancelar una reserva
-- RN-003 (2 horas de antelación) se comprueba en trg_reservas_bu.
-- Las butacas quedan libres porque solo cuentan las reservas no canceladas.
CREATE PROCEDURE sp_cancelar_reserva(IN p_reservaId INT UNSIGNED)
BEGIN
  DECLARE v_estado VARCHAR(10);

  SELECT estado INTO v_estado FROM Reservas WHERE id = p_reservaId;

  IF v_estado IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-09: la reserva no existe';
  END IF;

  IF v_estado = 'Cancelada' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-09: la reserva ya está cancelada';
  END IF;

  UPDATE Reservas SET estado = 'Cancelada' WHERE id = p_reservaId;
END//


-- -------------------------------------------------------------
-- GESTIÓN DE SALAS (RF-10, RF-11, RF-12)
-- -------------------------------------------------------------

-- RF-11: añadir una sala con sus butacas.
-- Crea p_filas filas con p_butacasPorFila butacas cada una.
-- RN-006 (no superar la capacidad) se comprueba en trg_butacas_bi.
CREATE PROCEDURE sp_crear_sala(
  IN p_numero SMALLINT UNSIGNED,
  IN p_capacidad SMALLINT UNSIGNED,
  IN p_tipoPantalla VARCHAR(30),
  IN p_filas TINYINT UNSIGNED,
  IN p_butacasPorFila TINYINT UNSIGNED)
BEGIN
  DECLARE v_salaId INT UNSIGNED;
  DECLARE v_fila INT;
  DECLARE v_numero INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  -- RI-004: una sala tiene al menos una butaca
  IF p_filas = 0 OR p_butacasPorFila = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-11: la sala debe tener al menos una butaca';
  END IF;

  START TRANSACTION;

  INSERT INTO Salas(numero, capacidad, tipoPantalla)
  VALUES (p_numero, p_capacidad, p_tipoPantalla);

  SET v_salaId = LAST_INSERT_ID();

  SET v_fila = 1;
  WHILE v_fila <= p_filas DO
    SET v_numero = 1;
    WHILE v_numero <= p_butacasPorFila DO
      INSERT INTO Butacas(salaId, fila, numero) VALUES (v_salaId, v_fila, v_numero);
      SET v_numero = v_numero + 1;
    END WHILE;
    SET v_fila = v_fila + 1;
  END WHILE;

  COMMIT;
END//

-- RF-12: eliminar una sala
-- RN-008: no se puede si tiene sesiones programadas
CREATE PROCEDURE sp_eliminar_sala(IN p_salaId INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT * FROM Salas WHERE id = p_salaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-12: la sala no existe';
  END IF;

  IF EXISTS (SELECT * FROM Sesiones WHERE salaId = p_salaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-008: la sala tiene sesiones programadas';
  END IF;

  -- Sus butacas se borran en cascada (composición Sala-Butaca)
  DELETE FROM Salas WHERE id = p_salaId;
END//


-- -------------------------------------------------------------
-- GESTIÓN DE VALORACIONES (RF-13, RF-14, RF-15)
-- -------------------------------------------------------------

-- RF-14: añadir una valoración
-- RN-005 la comprueba el CHECK de la tabla y que sea un espectador
-- lo comprueba trg_valoraciones_bi
CREATE PROCEDURE sp_crear_valoracion(
  IN p_usuarioId INT UNSIGNED,
  IN p_peliculaId INT UNSIGNED,
  IN p_puntuacion TINYINT UNSIGNED,
  IN p_comentario TEXT)
BEGIN
  -- RI-008: un espectador solo puede valorar una vez cada película
  IF EXISTS (SELECT * FROM Valoraciones
              WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-14: el espectador ya ha valorado esta película';
  END IF;

  INSERT INTO Valoraciones(usuarioId, peliculaId, puntuacion, comentario)
  VALUES (p_usuarioId, p_peliculaId, p_puntuacion, p_comentario);
END//

-- RF-15: eliminar una valoración propia
CREATE PROCEDURE sp_eliminar_valoracion(
  IN p_usuarioId INT UNSIGNED,
  IN p_peliculaId INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT * FROM Valoraciones
                  WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-15: el espectador no ha valorado esta película';
  END IF;

  DELETE FROM Valoraciones
   WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId;
END//

DELIMITER ;
