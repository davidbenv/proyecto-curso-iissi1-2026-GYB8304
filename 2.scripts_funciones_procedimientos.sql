USE cine;

DROP PROCEDURE IF EXISTS sp_valorar;
DROP PROCEDURE IF EXISTS sp_eliminar_sesion;
DROP PROCEDURE IF EXISTS sp_modificar_sesion;
DROP PROCEDURE IF EXISTS sp_programar_sesion;
DROP PROCEDURE IF EXISTS sp_validar_sesion;
DROP PROCEDURE IF EXISTS sp_cancelar_reserva;
DROP PROCEDURE IF EXISTS sp_pagar_reserva;
DROP PROCEDURE IF EXISTS sp_reservar;
DROP PROCEDURE IF EXISTS sp_crear_sala;
DROP PROCEDURE IF EXISTS sp_crear_pelicula;
DROP FUNCTION  IF EXISTS fn_nota_media;
DROP FUNCTION  IF EXISTS fn_precio_reserva;
DROP FUNCTION  IF EXISTS fn_butacas_disponibles;
DROP FUNCTION  IF EXISTS fn_minutos_limpieza;

DELIMITER //
  
-- Constante de negocio: tiempo de limpieza entre sesiones (RN-01)
CREATE FUNCTION fn_minutos_limpieza() RETURNS INT
DETERMINISTIC
BEGIN
  RETURN 15;
END//

-- Derivado RI-06: butacas libres de una sesión (no canceladas = ocupan)
CREATE FUNCTION fn_butacas_disponibles(p_sesion INT UNSIGNED) RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_libres INT;
  SELECT COUNT(*) INTO v_libres
    FROM Butacas b
    JOIN Sesiones s ON s.salaId = b.salaId
   WHERE s.id = p_sesion
     AND b.id NOT IN (SELECT rb.butacaId
                        FROM ReservaButacas rb
                        JOIN Reservas r ON r.id = rb.reservaId
                       WHERE r.sesionId = p_sesion
                         AND r.estado <> 'Cancelada');
  RETURN v_libres;
END//

-- Derivado RI-07 + RN-04: precio de una reserva (10 % con 4 o más butacas)
CREATE FUNCTION fn_precio_reserva(p_reserva INT UNSIGNED) RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_precio DECIMAL(6,2);
  DECLARE v_total DECIMAL(10,4);

  SELECT COUNT(*) INTO v_n FROM ReservaButacas WHERE reservaId = p_reserva;
  SELECT s.precio INTO v_precio
    FROM Reservas r JOIN Sesiones s ON s.id = r.sesionId
   WHERE r.id = p_reserva;

  SET v_total = v_n * IFNULL(v_precio, 0);
  IF v_n >= 4 THEN
    SET v_total = v_total * 0.90;
  END IF;
  RETURN ROUND(v_total, 2);
END//

-- Derivado RI-02: nota media (NULL si no hay valoraciones)
CREATE FUNCTION fn_nota_media(p_pelicula INT UNSIGNED) RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
  DECLARE v_media DECIMAL(3,2);
  SELECT ROUND(AVG(puntuacion), 2) INTO v_media
    FROM Valoraciones WHERE peliculaId = p_pelicula;
  RETURN v_media;
END//

-- RF-07 / RI-02 / RI-03: alta atómica de película con al menos un género
-- y una participación (la cardinalidad 1..* no es declarativa en SQL)
CREATE PROCEDURE sp_crear_pelicula(
  IN p_titulo VARCHAR(150), IN p_argumento TEXT, IN p_duracion SMALLINT UNSIGNED,
  IN p_clasificacion VARCHAR(5), IN p_genero VARCHAR(30), IN p_artista INT UNSIGNED)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  INSERT INTO Peliculas(titulo, argumento, duracion, clasificacionEdad)
  VALUES (p_titulo, p_argumento, p_duracion, p_clasificacion);
  INSERT INTO PeliculasGeneros(peliculaId, genero)
  VALUES (LAST_INSERT_ID(), p_genero);
  INSERT INTO Participaciones(peliculaId, artistaId)
  VALUES (LAST_INSERT_ID(), p_artista);
  COMMIT;
END//

-- RI-04 / RI-05: alta atómica de sala con sus butacas (filas A, B, C...)
CREATE PROCEDURE sp_crear_sala(
  IN p_numero SMALLINT UNSIGNED, IN p_capacidad SMALLINT UNSIGNED,
  IN p_tipo VARCHAR(30), IN p_filas INT, IN p_por_fila INT)
BEGIN
  DECLARE v_sala INT UNSIGNED;
  DECLARE v_f INT DEFAULT 1;
  DECLARE v_n INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_filas < 1 OR p_filas > 26 OR p_por_fila < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RI-04: una sala debe tener al menos una butaca (1-26 filas)';
  END IF;

  START TRANSACTION;
  INSERT INTO Salas(numero, capacidad, tipoPantalla) VALUES (p_numero, p_capacidad, p_tipo);
  SET v_sala = LAST_INSERT_ID();

  WHILE v_f <= p_filas DO
    SET v_n = 1;
    WHILE v_n <= p_por_fila DO
      INSERT INTO Butacas(salaId, fila, numero) VALUES (v_sala, CHAR(64 + v_f), v_n);
      SET v_n = v_n + 1;
    END WHILE;
    SET v_f = v_f + 1;
  END WHILE;
  COMMIT;
END//

-- RN-01 y RN-02: validación común de sesiones (la usan los triggers)
-- p_excluir = id de la sesión que se está modificando (NULL en altas)
CREATE PROCEDURE sp_validar_sesion(
  IN p_sala INT UNSIGNED, IN p_pelicula INT UNSIGNED,
  IN p_inicio DATETIME, IN p_excluir INT UNSIGNED)
BEGIN
  DECLARE v_dur INT;
  DECLARE v_fin DATETIME;
  DECLARE v_n INT;

  SELECT duracion INTO v_dur FROM Peliculas WHERE id = p_pelicula;
  IF v_dur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la película asignada no existe';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM Salas WHERE id = p_sala) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la sala asignada no existe';
  END IF;

  -- RN-01: intervalo ocupado = inicio + duración + limpieza
  SET v_fin = DATE_ADD(p_inicio, INTERVAL (v_dur + fn_minutos_limpieza()) MINUTE);
  SELECT COUNT(*) INTO v_n
    FROM Sesiones s JOIN Peliculas p ON p.id = s.peliculaId
   WHERE s.salaId = p_sala
     AND s.id <> IFNULL(p_excluir, 0)
     AND s.fechaHora < v_fin
     AND DATE_ADD(s.fechaHora, INTERVAL (p.duracion + fn_minutos_limpieza()) MINUTE) > p_inicio;
  IF v_n > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-01: la sala está ocupada en ese intervalo (incluye limpieza)';
  END IF;

  -- RN-02: máximo 4 sesiones por película y día (según fecha de inicio)
  SELECT COUNT(*) INTO v_n
    FROM Sesiones
   WHERE peliculaId = p_pelicula
     AND DATE(fechaHora) = DATE(p_inicio)
     AND id <> IFNULL(p_excluir, 0);
  IF v_n >= 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RN-02: la película ya tiene 4 sesiones ese día';
  END IF;
END//

-- RF-06: gestionar sesiones (las reglas las aplican los triggers)
CREATE PROCEDURE sp_programar_sesion(
  IN p_pelicula INT UNSIGNED, IN p_sala INT UNSIGNED,
  IN p_fechaHora DATETIME, IN p_precio DECIMAL(6,2))
BEGIN
  INSERT INTO Sesiones(peliculaId, salaId, fechaHora, precio)
  VALUES (p_pelicula, p_sala, p_fechaHora, p_precio);
END//

CREATE PROCEDURE sp_modificar_sesion(
  IN p_id INT UNSIGNED, IN p_pelicula INT UNSIGNED, IN p_sala INT UNSIGNED,
  IN p_fechaHora DATETIME, IN p_precio DECIMAL(6,2))
BEGIN
  IF NOT EXISTS (SELECT 1 FROM Sesiones WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la sesión no existe';
  END IF;
  UPDATE Sesiones
     SET peliculaId = p_pelicula, salaId = p_sala,
         fechaHora = p_fechaHora, precio = p_precio
   WHERE id = p_id;
END//

CREATE PROCEDURE sp_eliminar_sesion(IN p_id INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM Sesiones WHERE id = p_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-06: la sesión no existe';
  END IF;
  DELETE FROM Sesiones WHERE id = p_id;
END//

-- RF-02: reservar butacas. p_butacas = lista de ids separados por comas.
-- Se bloquea la fila de la sesión para evitar sobreventa concurrente.
CREATE PROCEDURE sp_reservar(
  IN p_usuario INT UNSIGNED, IN p_sesion INT UNSIGNED,
  IN p_butacas VARCHAR(500), OUT p_codigo VARCHAR(20))
BEGIN
  DECLARE v_resto VARCHAR(500);
  DECLARE v_item  VARCHAR(20);
  DECLARE v_n     INT;
  DECLARE v_reserva INT UNSIGNED;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_resto = REPLACE(IFNULL(p_butacas, ''), ' ', '');
  IF v_resto = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: una reserva debe incluir al menos una butaca';
  END IF;

  START TRANSACTION;

  SELECT COUNT(*) INTO v_n FROM Sesiones WHERE id = p_sesion FOR UPDATE;
  IF v_n = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-02: la sesión no existe';
  END IF;

  SET p_codigo = UPPER(SUBSTRING(REPLACE(UUID(), '-', ''), 1, 12));
  INSERT INTO Reservas(codigo, usuarioId, sesionId) VALUES (p_codigo, p_usuario, p_sesion);
  SET v_reserva = LAST_INSERT_ID();

  WHILE CHAR_LENGTH(v_resto) > 0 DO
    SET v_item = SUBSTRING_INDEX(v_resto, ',', 1);
    IF LOCATE(',', v_resto) > 0 THEN
      SET v_resto = SUBSTRING(v_resto, LOCATE(',', v_resto) + 1);
    ELSE
      SET v_resto = '';
    END IF;
    INSERT INTO ReservaButacas(reservaId, butacaId) VALUES (v_reserva, CAST(v_item AS UNSIGNED));
  END WHILE;

  COMMIT;
END//

-- RF-04: pagar reserva (transición validada por trigger)
CREATE PROCEDURE sp_pagar_reserva(IN p_reserva INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM Reservas WHERE id = p_reserva) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-04: la reserva no existe';
  END IF;
  UPDATE Reservas SET estado = 'Pagada' WHERE id = p_reserva;
END//

-- RF-03 + RN-03: cancelar reserva. Las butacas quedan libres porque la
-- disponibilidad se deriva de las reservas no canceladas.
CREATE PROCEDURE sp_cancelar_reserva(IN p_reserva INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM Reservas WHERE id = p_reserva) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-03: la reserva no existe';
  END IF;
  UPDATE Reservas SET estado = 'Cancelada' WHERE id = p_reserva;
END//

-- RF-05: valorar película (la nota media se recalcula al consultarla)
CREATE PROCEDURE sp_valorar(
  IN p_usuario INT UNSIGNED, IN p_pelicula INT UNSIGNED,
  IN p_puntuacion TINYINT UNSIGNED, IN p_comentario TEXT)
BEGIN
  DECLARE EXIT HANDLER FOR 1062
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RF-05: el espectador ya ha valorado esta película';

  INSERT INTO Valoraciones(usuarioId, peliculaId, puntuacion, comentario)
  VALUES (p_usuario, p_pelicula, p_puntuacion, p_comentario);
END//

DELIMITER ;
