-- =============================================================
-- 3. SCRIPT DE CURSORES Y LISTADOS DE CONSULTAS
-- =============================================================

USE cine;

DROP PROCEDURE IF EXISTS sp_ocupacion_sesiones;
DROP PROCEDURE IF EXISTS sp_ingresos_peliculas;

DELIMITER //

-- -------------------------------------------------------------
-- CURSOR 1 (RF-01): ocupación de las sesiones futuras
-- Recorre las sesiones futuras y calcula cuántas butacas tiene la sala,
-- cuántas quedan libres y el porcentaje de ocupación.
-- -------------------------------------------------------------
CREATE PROCEDURE sp_ocupacion_sesiones()
BEGIN
  DECLARE v_fin INT DEFAULT 0;
  DECLARE v_sesionId INT UNSIGNED;
  DECLARE v_titulo VARCHAR(150);
  DECLARE v_sala SMALLINT UNSIGNED;
  DECLARE v_fechaHora DATETIME;
  DECLARE v_total INT;
  DECLARE v_libres INT;

  DECLARE c_sesiones CURSOR FOR
    SELECT s.id, p.titulo, sa.numero, s.fechaHora
      FROM Sesiones s
      JOIN Peliculas p ON p.id = s.peliculaId
      JOIN Salas sa ON sa.id = s.salaId
     WHERE s.fechaHora > NOW()
     ORDER BY s.fechaHora;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;

  DROP TEMPORARY TABLE IF EXISTS tmp_ocupacion;
  CREATE TEMPORARY TABLE tmp_ocupacion (
    sesionId       INT UNSIGNED,
    titulo         VARCHAR(150),
    sala           SMALLINT UNSIGNED,
    fechaHora      DATETIME,
    butacasTotales INT,
    butacasLibres  INT,
    ocupacion      DECIMAL(5,2)
  );

  OPEN c_sesiones;

  bucle: LOOP
    FETCH c_sesiones INTO v_sesionId, v_titulo, v_sala, v_fechaHora;
    IF v_fin = 1 THEN
      LEAVE bucle;
    END IF;

    SELECT COUNT(*) INTO v_total
      FROM Butacas b
      JOIN Sesiones s ON s.salaId = b.salaId
     WHERE s.id = v_sesionId;

    SET v_libres = fn_butacas_disponibles(v_sesionId);

    INSERT INTO tmp_ocupacion
    VALUES (v_sesionId, v_titulo, v_sala, v_fechaHora, v_total, v_libres,
            (v_total - v_libres) * 100 / v_total);
  END LOOP;

  CLOSE c_sesiones;

  SELECT * FROM tmp_ocupacion;
  DROP TEMPORARY TABLE tmp_ocupacion;
END//

-- -------------------------------------------------------------
-- CURSOR 2 (RF-07 / RN-004): entradas vendidas e ingresos por película
-- Solo se tienen en cuenta las reservas pagadas. El precio de cada
-- reserva se calcula con fn_precio_reserva (aplica el descuento de grupo).
-- -------------------------------------------------------------
CREATE PROCEDURE sp_ingresos_peliculas()
BEGIN
  DECLARE v_fin INT DEFAULT 0;
  DECLARE v_peliculaId INT UNSIGNED;
  DECLARE v_titulo VARCHAR(150);
  DECLARE v_entradas INT;
  DECLARE v_ingresos DECIMAL(10,2);

  DECLARE c_peliculas CURSOR FOR
    SELECT id, titulo FROM Peliculas;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;

  DROP TEMPORARY TABLE IF EXISTS tmp_ingresos;
  CREATE TEMPORARY TABLE tmp_ingresos (
    titulo   VARCHAR(150),
    entradas INT,
    ingresos DECIMAL(10,2)
  );

  OPEN c_peliculas;

  bucle: LOOP
    FETCH c_peliculas INTO v_peliculaId, v_titulo;
    IF v_fin = 1 THEN
      LEAVE bucle;
    END IF;

    SELECT COUNT(*) INTO v_entradas
      FROM ReservaButacas rb
      JOIN Reservas r ON r.id = rb.reservaId
      JOIN Sesiones s ON s.id = r.sesionId
     WHERE s.peliculaId = v_peliculaId
       AND r.estado = 'Pagada';

    SELECT IFNULL(SUM(fn_precio_reserva(r.id)), 0) INTO v_ingresos
      FROM Reservas r
      JOIN Sesiones s ON s.id = r.sesionId
     WHERE s.peliculaId = v_peliculaId
       AND r.estado = 'Pagada';

    INSERT INTO tmp_ingresos VALUES (v_titulo, v_entradas, v_ingresos);
  END LOOP;

  CLOSE c_peliculas;

  SELECT * FROM tmp_ingresos ORDER BY ingresos DESC;
  DROP TEMPORARY TABLE tmp_ingresos;
END//

DELIMITER ;


-- =============================================================
-- LISTADOS DE CONSULTAS
-- =============================================================

-- RF-01: cartelera. Sesiones futuras de una película con su fecha,
-- sala, precio y número de butacas disponibles
SELECT s.id AS sesion, s.fechaHora, sa.numero AS sala, sa.tipoPantalla,
       s.precio, fn_butacas_disponibles(s.id) AS butacasDisponibles
  FROM Sesiones s
  JOIN Peliculas p ON p.id = s.peliculaId
  JOIN Salas sa ON sa.id = s.salaId
 WHERE p.titulo = 'Inception'
   AND s.fechaHora > NOW()
 ORDER BY s.fechaHora;

-- RF-01: fila y número de las butacas libres de una sesión
-- (se busca la primera sesión de Inception en la Sala 1)
SELECT b.fila, b.numero
  FROM Butacas b
  JOIN Sesiones s ON s.salaId = b.salaId
 WHERE s.id = (SELECT MIN(s2.id)
                 FROM Sesiones s2
                 JOIN Peliculas p ON p.id = s2.peliculaId
                 JOIN Salas sa ON sa.id = s2.salaId
                WHERE p.titulo = 'Inception' AND sa.numero = 1)
   AND b.id NOT IN (SELECT rb.butacaId
                      FROM ReservaButacas rb
                      JOIN Reservas r ON r.id = rb.reservaId
                     WHERE r.sesionId = s.id
                       AND r.estado <> 'Cancelada')
 ORDER BY b.fila, b.numero;

-- RF-04: catálogo de películas con sus géneros, artistas y nota media
SELECT p.titulo, p.argumento, p.duracion, p.clasificacionEdad,
       (SELECT GROUP_CONCAT(g.genero SEPARATOR ', ')
          FROM PeliculasGeneros g
         WHERE g.peliculaId = p.id) AS generos,
       (SELECT GROUP_CONCAT(CONCAT(a.nombre, ' ', a.apellido) SEPARATOR ', ')
          FROM Participaciones pa
          JOIN Artistas a ON a.id = pa.artistaId
         WHERE pa.peliculaId = p.id) AS artistas,
       fn_nota_media(p.id) AS notaMedia
  FROM Peliculas p
 ORDER BY p.titulo;

-- RF-07: reservas de un espectador con su código, película, fecha y hora
-- de la sesión, estado, butacas reservadas y precio total
SELECT r.codigo, p.titulo, s.fechaHora, r.estado,
       GROUP_CONCAT(CONCAT('F', b.fila, '-', b.numero) ORDER BY b.fila, b.numero SEPARATOR ', ') AS butacas,
       fn_precio_reserva(r.id) AS precioTotal
  FROM Reservas r
  JOIN Usuarios u ON u.id = r.usuarioId
  JOIN Sesiones s ON s.id = r.sesionId
  JOIN Peliculas p ON p.id = s.peliculaId
  JOIN ReservaButacas rb ON rb.reservaId = r.id
  JOIN Butacas b ON b.id = rb.butacaId
 WHERE u.email = 'mclovin@gmail.com'
 GROUP BY r.id, r.codigo, p.titulo, s.fechaHora, r.estado
 ORDER BY s.fechaHora;

-- RF-10: salas del cine con su capacidad, tipo de pantalla,
-- número de filas y número de butacas
SELECT sa.numero, sa.capacidad, sa.tipoPantalla,
       COUNT(DISTINCT b.fila) AS filas,
       COUNT(b.id) AS butacas
  FROM Salas sa
  LEFT JOIN Butacas b ON b.salaId = sa.id
 GROUP BY sa.id, sa.numero, sa.capacidad, sa.tipoPantalla
 ORDER BY sa.numero;

-- RF-10: butacas (fila y número) de una sala concreta
SELECT b.fila, b.numero
  FROM Butacas b
  JOIN Salas sa ON sa.id = b.salaId
 WHERE sa.numero = 1
 ORDER BY b.fila, b.numero;

-- RF-13: valoraciones de una película con su puntuación, comentario y fecha
SELECT u.nombre, v.puntuacion, v.comentario, v.fecha
  FROM Valoraciones v
  JOIN Usuarios u ON u.id = v.usuarioId
  JOIN Peliculas p ON p.id = v.peliculaId
 WHERE p.titulo = 'Inception'
 ORDER BY v.fecha DESC;

-- RF-13: nota media de una película
SELECT p.titulo, fn_nota_media(p.id) AS notaMedia
  FROM Peliculas p
 WHERE p.titulo = 'Inception';

-- Llamadas a los procedimientos con cursores
CALL sp_ocupacion_sesiones();
CALL sp_ingresos_peliculas();
