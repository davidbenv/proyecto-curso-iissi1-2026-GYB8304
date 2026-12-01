USE cine;

DROP PROCEDURE IF EXISTS sp_informe_ocupacion;
DROP PROCEDURE IF EXISTS sp_informe_ingresos;

DELIMITER //

-- Cursor 1: ocupación de las sesiones futuras
CREATE PROCEDURE sp_informe_ocupacion()
BEGIN
  DECLARE v_fin     INT DEFAULT 0;
  DECLARE v_sesion  INT UNSIGNED;
  DECLARE v_total   INT;
  DECLARE v_libres  INT;

  DECLARE c_sesiones CURSOR FOR
    SELECT s.id,
           (SELECT COUNT(*) FROM Butacas b WHERE b.salaId = s.salaId)
      FROM Sesiones s
     WHERE s.fechaHora > NOW();
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;

  DROP TEMPORARY TABLE IF EXISTS tmp_ocupacion;
  CREATE TEMPORARY TABLE tmp_ocupacion (
    sesionId       INT UNSIGNED,
    titulo         VARCHAR(150),
    sala           SMALLINT UNSIGNED,
    fechaHora      DATETIME,
    butacasTotales INT,
    butacasLibres  INT,
    ocupacionPct   DECIMAL(5,2)
  );

  OPEN c_sesiones;
  bucle: LOOP
    FETCH c_sesiones INTO v_sesion, v_total;
    IF v_fin = 1 THEN
      LEAVE bucle;
    END IF;

    SET v_libres = fn_butacas_disponibles(v_sesion);

    INSERT INTO tmp_ocupacion
    SELECT s.id, p.titulo, sa.numero, s.fechaHora, v_total, v_libres,
           ROUND(100 * (v_total - v_libres) / v_total, 2)
      FROM Sesiones s
      JOIN Peliculas p ON p.id = s.peliculaId
      JOIN Salas sa    ON sa.id = s.salaId
     WHERE s.id = v_sesion;
  END LOOP;
  CLOSE c_sesiones;

  SELECT * FROM tmp_ocupacion ORDER BY fechaHora;
  DROP TEMPORARY TABLE tmp_ocupacion;
END//

-- Cursor 2: ingresos por película (reservas Pagadas, con RN-04 aplicada)
CREATE PROCEDURE sp_informe_ingresos()
BEGIN
  DECLARE v_fin       INT DEFAULT 0;
  DECLARE v_pelicula  INT UNSIGNED;
  DECLARE v_titulo    VARCHAR(150);
  DECLARE v_ingresos  DECIMAL(10,2);
  DECLARE v_entradas  INT;

  DECLARE c_peliculas CURSOR FOR SELECT id, titulo FROM Peliculas ORDER BY titulo;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;

  DROP TEMPORARY TABLE IF EXISTS tmp_ingresos;
  CREATE TEMPORARY TABLE tmp_ingresos (
    peliculaId INT UNSIGNED,
    titulo     VARCHAR(150),
    entradas   INT,
    ingresos   DECIMAL(10,2)
  );

  OPEN c_peliculas;
  bucle: LOOP
    FETCH c_peliculas INTO v_pelicula, v_titulo;
    IF v_fin = 1 THEN
      LEAVE bucle;
    END IF;

    SELECT IFNULL(SUM(fn_precio_reserva(r.id)), 0)
      INTO v_ingresos
      FROM Reservas r JOIN Sesiones s ON s.id = r.sesionId
     WHERE s.peliculaId = v_pelicula AND r.estado = 'Pagada';

    SELECT COUNT(*)
      INTO v_entradas
      FROM ReservaButacas rb
      JOIN Reservas r ON r.id = rb.reservaId
      JOIN Sesiones s ON s.id = r.sesionId
     WHERE s.peliculaId = v_pelicula AND r.estado = 'Pagada';

    INSERT INTO tmp_ingresos VALUES (v_pelicula, v_titulo, v_entradas, v_ingresos);
  END LOOP;
  CLOSE c_peliculas;

  SELECT * FROM tmp_ingresos ORDER BY ingresos DESC;
  DROP TEMPORARY TABLE tmp_ingresos;
END//

DELIMITER ;

-- LISTADOS DE CONSULTAS

-- RF-01 / RF-02: cartelera = sesiones futuras con fecha, sala, precio
-- y número de butacas disponibles.
SELECT s.id AS sesion, p.titulo, s.fechaHora, sa.numero AS sala,
       sa.tipoPantalla, s.precio, fn_butacas_disponibles(s.id) AS butacasLibres
  FROM Sesiones s
  JOIN Peliculas p ON p.id = s.peliculaId
  JOIN Salas sa    ON sa.id = s.salaId
 WHERE s.fechaHora > NOW()
 ORDER BY s.fechaHora;

-- RF-01: sesiones futuras de una película concreta (cambiar el título)
SELECT s.id AS sesion, s.fechaHora, sa.numero AS sala, s.precio,
       fn_butacas_disponibles(s.id) AS butacasLibres
  FROM Sesiones s
  JOIN Peliculas p ON p.id = s.peliculaId
  JOIN Salas sa    ON sa.id = s.salaId
 WHERE p.titulo = 'Inception' AND s.fechaHora > NOW()
 ORDER BY s.fechaHora;

-- RF-01: mapa de butacas de una sesión (fila, número y si está libre)
-- Cambiar @sesion_consulta por el id de la sesión deseada.
SET @sesion_consulta = 1;
SELECT b.fila, b.numero,
       IF(b.id IN (SELECT rb.butacaId
                     FROM ReservaButacas rb JOIN Reservas r ON r.id = rb.reservaId
                    WHERE r.sesionId = @sesion_consulta AND r.estado <> 'Cancelada'),
          'Ocupada', 'Libre') AS estado
  FROM Butacas b
  JOIN Sesiones s ON s.salaId = b.salaId
 WHERE s.id = @sesion_consulta
 ORDER BY b.fila, b.numero;

-- RF-08: historial de reservas de un espectador con su precio calculado
SELECT r.codigo, p.titulo, s.fechaHora, r.estado, r.fechaCompra,
       COUNT(rb.butacaId) AS butacas, fn_precio_reserva(r.id) AS precioTotal
  FROM Reservas r
  JOIN Usuarios u        ON u.id = r.usuarioId
  JOIN Sesiones s        ON s.id = r.sesionId
  JOIN Peliculas p       ON p.id = s.peliculaId
  JOIN ReservaButacas rb ON rb.reservaId = r.id
 WHERE u.email = 'mclovin@correo.es'
 GROUP BY r.id, r.codigo, p.titulo, s.fechaHora, r.estado, r.fechaCompra
 ORDER BY r.fechaCompra DESC;

-- RI-02 / RI-03: ficha de películas (géneros, reparto y nota media)
SELECT p.id, p.titulo, p.duracion, p.clasificacionEdad,
       (SELECT GROUP_CONCAT(g.genero SEPARATOR ', ')
          FROM PeliculasGeneros g WHERE g.peliculaId = p.id) AS generos,
       (SELECT GROUP_CONCAT(CONCAT(a.nombre, ' ', a.apellido) SEPARATOR ', ')
          FROM Participaciones pa JOIN Artistas a ON a.id = pa.artistaId
         WHERE pa.peliculaId = p.id) AS reparto,
       fn_nota_media(p.id) AS notaMedia
  FROM Peliculas p
 ORDER BY p.titulo;

-- Películas mejor valoradas (solo las que tienen valoraciones)
SELECT p.titulo, fn_nota_media(p.id) AS notaMedia, COUNT(v.id) AS valoraciones
  FROM Peliculas p JOIN Valoraciones v ON v.peliculaId = p.id
 GROUP BY p.id, p.titulo
 ORDER BY notaMedia DESC, valoraciones DESC;

-- Películas de un género
SELECT p.titulo
  FROM Peliculas p JOIN PeliculasGeneros g ON g.peliculaId = p.id
 WHERE g.genero = 'Ciencia ficción'
 ORDER BY p.titulo;
