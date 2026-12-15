-- Script de cursores y listados de consultas

DELIMITER //

-- ============================================================
-- CURSORES
-- ============================================================

-- RF-01: Informe de ocupación de las sesiones futuras.
-- Recorre las sesiones futuras con un cursor y calcula las butacas totales,
-- las libres y el porcentaje de ocupación de cada una.
CREATE OR REPLACE PROCEDURE informe_ocupacion_sesiones()
BEGIN
    DECLARE v_fin BOOLEAN DEFAULT FALSE;
    DECLARE v_sesionId INT;
    DECLARE v_titulo VARCHAR(255);
    DECLARE v_sala INT;
    DECLARE v_fechaHora DATETIME;
    DECLARE v_totalButacas INT;
    DECLARE v_butacasLibres INT;

    DECLARE cursorSesiones CURSOR FOR
        SELECT s.id, p.titulo, sa.numero, s.fechaHora
        FROM Sesiones s
        JOIN Peliculas p ON s.peliculaId = p.id
        JOIN Salas sa ON s.salaId = sa.id
        WHERE s.fechaHora > NOW()
        ORDER BY s.fechaHora;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    DROP TEMPORARY TABLE IF EXISTS InformeOcupacion;
    CREATE TEMPORARY TABLE InformeOcupacion (
        sesionId INT,
        titulo VARCHAR(255),
        sala INT,
        fechaHora DATETIME,
        butacasTotales INT,
        butacasLibres INT,
        porcentajeOcupacion DECIMAL(10, 2)
    );

    OPEN cursorSesiones;

    bucle: LOOP
        FETCH cursorSesiones INTO v_sesionId, v_titulo, v_sala, v_fechaHora;
        IF v_fin THEN
            LEAVE bucle;
        END IF;

        SELECT COUNT(*) INTO v_totalButacas
        FROM Butacas b
        JOIN Sesiones s ON b.salaId = s.salaId
        WHERE s.id = v_sesionId;

        SET v_butacasLibres = calcular_butacas_disponibles(v_sesionId);

        INSERT INTO InformeOcupacion
        VALUES (v_sesionId, v_titulo, v_sala, v_fechaHora, v_totalButacas, v_butacasLibres,
                (v_totalButacas - v_butacasLibres) * 100 / v_totalButacas);
    END LOOP;

    CLOSE cursorSesiones;

    SELECT * FROM InformeOcupacion;
END//

-- RF-07 y RN-004: Informe de entradas vendidas e ingresos por película.
-- Solo cuentan las reservas pagadas. El precio de cada reserva se calcula
-- con calcular_precio_reserva (que aplica el descuento de grupo).
CREATE OR REPLACE PROCEDURE informe_ingresos_peliculas()
BEGIN
    DECLARE v_fin BOOLEAN DEFAULT FALSE;
    DECLARE v_peliculaId INT;
    DECLARE v_titulo VARCHAR(255);
    DECLARE v_entradas INT;
    DECLARE v_ingresos DECIMAL(10, 2);

    DECLARE cursorPeliculas CURSOR FOR
        SELECT id, titulo
        FROM Peliculas;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    DROP TEMPORARY TABLE IF EXISTS InformeIngresos;
    CREATE TEMPORARY TABLE InformeIngresos (
        titulo VARCHAR(255),
        entradas INT,
        ingresos DECIMAL(10, 2)
    );

    OPEN cursorPeliculas;

    bucle: LOOP
        FETCH cursorPeliculas INTO v_peliculaId, v_titulo;
        IF v_fin THEN
            LEAVE bucle;
        END IF;

        -- Entradas vendidas (butacas de reservas pagadas)
        SELECT COUNT(*) INTO v_entradas
        FROM ReservaButacas rb
        JOIN Reservas r ON rb.reservaId = r.id
        JOIN Sesiones s ON r.sesionId = s.id
        WHERE s.peliculaId = v_peliculaId
        AND r.estado = 'PAGADA';

        -- Ingresos de las reservas pagadas
        SELECT COALESCE(SUM(calcular_precio_reserva(r.id)), 0) INTO v_ingresos
        FROM Reservas r
        JOIN Sesiones s ON r.sesionId = s.id
        WHERE s.peliculaId = v_peliculaId
        AND r.estado = 'PAGADA';

        INSERT INTO InformeIngresos
        VALUES (v_titulo, v_entradas, v_ingresos);
    END LOOP;

    CLOSE cursorPeliculas;

    SELECT * FROM InformeIngresos ORDER BY ingresos DESC;
END//

DELIMITER ;


-- ============================================================
-- VISTAS
-- ============================================================

-- RF-01: Cartelera (sesiones futuras con su fecha, sala, precio y butacas disponibles)
CREATE OR REPLACE VIEW VistaCartelera AS
SELECT
    s.id AS sesionId,
    p.titulo AS pelicula,
    s.fechaHora,
    sa.numero AS sala,
    sa.tipoPantalla,
    s.precio,
    calcular_butacas_disponibles(s.id) AS butacasDisponibles
FROM
    Sesiones s
JOIN
    Peliculas p ON s.peliculaId = p.id
JOIN
    Salas sa ON s.salaId = sa.id
WHERE
    s.fechaHora > NOW();

-- RF-07: Reservas de los espectadores (código, película, fecha, estado, butacas y precio total)
CREATE OR REPLACE VIEW VistaReservas AS
SELECT
    r.id AS reservaId,
    u.email AS emailEspectador,
    r.codigo,
    p.titulo AS pelicula,
    s.fechaHora,
    r.estado,
    COUNT(rb.id) AS numeroButacas,
    calcular_precio_reserva(r.id) AS precioTotal
FROM
    Reservas r
JOIN
    Usuarios u ON r.usuarioId = u.id
JOIN
    Sesiones s ON r.sesionId = s.id
JOIN
    Peliculas p ON s.peliculaId = p.id
LEFT JOIN
    ReservaButacas rb ON r.id = rb.reservaId
GROUP BY
    r.id, u.email, r.codigo, p.titulo, s.fechaHora, r.estado;


-- ============================================================
-- LISTADOS DE CONSULTAS
-- ============================================================

-- RF-01: Sesiones futuras de una película
SELECT * FROM VistaCartelera
WHERE pelicula = 'Inception'
ORDER BY fechaHora;

-- RF-01: Fila y número de las butacas libres de una sesión
SELECT b.fila, b.numero
FROM Butacas b
JOIN Sesiones s ON b.salaId = s.salaId
WHERE s.id = 1
AND b.id NOT IN (
    SELECT rb.butacaId
    FROM ReservaButacas rb
    JOIN Reservas r ON rb.reservaId = r.id
    WHERE r.sesionId = 1
    AND r.estado <> 'CANCELADA'
)
ORDER BY b.fila, b.numero;

-- RF-04: Catálogo de películas con sus géneros, artistas y nota media
SELECT
    p.titulo,
    p.argumento,
    p.duracion,
    p.clasificacionEdad,
    (SELECT GROUP_CONCAT(pg.genero SEPARATOR ', ')
     FROM PeliculasGeneros pg
     WHERE pg.peliculaId = p.id) AS generos,
    (SELECT GROUP_CONCAT(CONCAT(a.nombre, ' ', a.apellido) SEPARATOR ', ')
     FROM Participaciones pa
     JOIN Artistas a ON pa.artistaId = a.id
     WHERE pa.peliculaId = p.id) AS artistas,
    calcular_nota_media(p.id) AS notaMedia
FROM Peliculas p
ORDER BY p.titulo;

-- RF-07: Reservas de un espectador
SELECT codigo, pelicula, fechaHora, estado, numeroButacas, precioTotal
FROM VistaReservas
WHERE emailEspectador = 'mclovin@gmail.com'
ORDER BY fechaHora;

-- RF-07: Butacas (fila y número) de una reserva
SELECT b.fila, b.numero
FROM ReservaButacas rb
JOIN Butacas b ON rb.butacaId = b.id
JOIN Reservas r ON rb.reservaId = r.id
WHERE r.codigo = 'RES-00001'
ORDER BY b.fila, b.numero;

-- RF-10: Salas del cine con su capacidad, tipo de pantalla, número de filas y de butacas
SELECT
    sa.numero,
    sa.capacidad,
    sa.tipoPantalla,
    COUNT(DISTINCT b.fila) AS filas,
    COUNT(b.id) AS butacas
FROM Salas sa
LEFT JOIN Butacas b ON sa.id = b.salaId
GROUP BY sa.id, sa.numero, sa.capacidad, sa.tipoPantalla
ORDER BY sa.numero;

-- RF-13: Valoraciones de una película con su puntuación, comentario y fecha
SELECT u.nombre, v.puntuacion, v.comentario, v.fecha
FROM Valoraciones v
JOIN Usuarios u ON v.usuarioId = u.id
JOIN Peliculas p ON v.peliculaId = p.id
WHERE p.titulo = 'Inception'
ORDER BY v.fecha DESC;

-- RF-13: Nota media de una película
SELECT titulo, calcular_nota_media(id) AS notaMedia
FROM Peliculas
WHERE titulo = 'Inception';

-- Llamadas a los procedimientos con cursores
CALL informe_ocupacion_sesiones();
CALL informe_ingresos_peliculas();
