-- Script de creación de funciones y procedimientos

DELIMITER //

-- ============================================================
-- FUNCIONES (atributos derivados del modelo conceptual)
-- ============================================================

-- RI-006: Sesion./butacasDisponibles
-- Butacas de la sala menos las que están en reservas no canceladas de la sesión
CREATE OR REPLACE FUNCTION calcular_butacas_disponibles(p_sesionId INT)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_totalButacas INT;
    DECLARE v_butacasOcupadas INT;

    -- Butacas de la sala de la sesión
    SELECT COUNT(*) INTO v_totalButacas
    FROM Butacas b
    JOIN Sesiones s ON b.salaId = s.salaId
    WHERE s.id = p_sesionId;

    -- Butacas que ya están en reservas no canceladas
    SELECT COUNT(*) INTO v_butacasOcupadas
    FROM ReservaButacas rb
    JOIN Reservas r ON rb.reservaId = r.id
    WHERE r.sesionId = p_sesionId
    AND r.estado <> 'CANCELADA';

    RETURN v_totalButacas - v_butacasOcupadas;
END//

-- RI-007 y RN-004: Reserva./precio
-- Precio de la sesión por el número de butacas, con un 10 % de descuento si son 4 o más
CREATE OR REPLACE FUNCTION calcular_precio_reserva(p_reservaId INT)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE v_numeroButacas INT;
    DECLARE v_precioSesion DECIMAL(10, 2);
    DECLARE v_precioTotal DECIMAL(10, 2);

    -- Número de butacas de la reserva
    SELECT COUNT(*) INTO v_numeroButacas
    FROM ReservaButacas
    WHERE reservaId = p_reservaId;

    -- Precio de la sesión de la reserva
    SELECT s.precio INTO v_precioSesion
    FROM Reservas r
    JOIN Sesiones s ON r.sesionId = s.id
    WHERE r.id = p_reservaId;

    SET v_precioTotal = v_numeroButacas * v_precioSesion;

    -- RN-004: descuento del 10 % por reserva de grupo
    IF v_numeroButacas >= 4 THEN
        SET v_precioTotal = v_precioTotal * 0.90;
    END IF;

    RETURN v_precioTotal;
END//

-- RI-002: Pelicula./notaMedia
-- Media de las puntuaciones de la película (NULL si no tiene valoraciones)
CREATE OR REPLACE FUNCTION calcular_nota_media(p_peliculaId INT)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE v_notaMedia DECIMAL(10, 2);

    SELECT AVG(puntuacion) INTO v_notaMedia
    FROM Valoraciones
    WHERE peliculaId = p_peliculaId;

    RETURN v_notaMedia;
END//


-- ============================================================
-- GESTIÓN DE SESIONES (RF-01, RF-02, RF-03)
-- ============================================================

-- RN-001 y RN-002: comprobaciones de una sesión.
-- Lo usan los triggers de Sesiones al insertar y al modificar.
-- p_sesionId es el id de la sesión que se modifica (0 si es nueva) para no compararla consigo misma.
CREATE OR REPLACE PROCEDURE validar_sesion(
    IN p_salaId INT,
    IN p_peliculaId INT,
    IN p_fechaHora DATETIME,
    IN p_sesionId INT
)
BEGIN
    DECLARE v_duracion INT;
    DECLARE v_fin DATETIME;
    DECLARE v_numeroSesiones INT;

    SELECT duracion INTO v_duracion
    FROM Peliculas
    WHERE id = p_peliculaId;

    -- RN-001: la sesión ocupa la sala desde su inicio hasta inicio + duración + 15 minutos de limpieza
    SET v_fin = DATE_ADD(p_fechaHora, INTERVAL v_duracion + 15 MINUTE);

    SELECT COUNT(*) INTO v_numeroSesiones
    FROM Sesiones s
    JOIN Peliculas p ON s.peliculaId = p.id
    WHERE s.salaId = p_salaId
    AND s.id <> p_sesionId
    AND s.fechaHora < v_fin
    AND p_fechaHora < DATE_ADD(s.fechaHora, INTERVAL p.duracion + 15 MINUTE);

    IF v_numeroSesiones > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-001: La sala ya tiene otra sesión en ese horario.';
    END IF;

    -- RN-002: una película no puede tener más de 4 sesiones el mismo día
    SELECT COUNT(*) INTO v_numeroSesiones
    FROM Sesiones
    WHERE peliculaId = p_peliculaId
    AND DATE(fechaHora) = DATE(p_fechaHora)
    AND id <> p_sesionId;

    IF v_numeroSesiones >= 4 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-002: La película ya tiene 4 sesiones ese día.';
    END IF;
END//

-- RF-02: Añadir una sesión a la cartelera
-- (RN-001 y RN-002 se comprueban en el trigger validar_nueva_sesion)
CREATE OR REPLACE PROCEDURE crear_sesion(
    IN p_peliculaId INT,
    IN p_salaId INT,
    IN p_fechaHora DATETIME,
    IN p_precio DECIMAL(10, 2)
)
BEGIN
    INSERT INTO Sesiones (peliculaId, salaId, fechaHora, precio)
    VALUES (p_peliculaId, p_salaId, p_fechaHora, p_precio);
END//

-- RF-03: Eliminar una sesión
-- RN-007: no se puede si tiene reservas pendientes o pagadas.
-- Las reservas canceladas se borran antes, porque si no la FK de Reservas no deja borrar la sesión.
CREATE OR REPLACE PROCEDURE eliminar_sesion(
    IN p_sesionId INT
)
BEGIN
    DECLARE v_reservasActivas INT;

    IF NOT EXISTS (SELECT * FROM Sesiones WHERE id = p_sesionId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-03: La sesión no existe.';
    END IF;

    SELECT COUNT(*) INTO v_reservasActivas
    FROM Reservas
    WHERE sesionId = p_sesionId
    AND estado IN ('PENDIENTE', 'PAGADA');

    IF v_reservasActivas > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-007: La sesión tiene reservas pendientes o pagadas.';
    END IF;

    DELETE FROM Reservas WHERE sesionId = p_sesionId AND estado = 'CANCELADA';
    DELETE FROM Sesiones WHERE id = p_sesionId;
END//


-- ============================================================
-- GESTIÓN DEL CATÁLOGO (RF-04, RF-05, RF-06)
-- ============================================================

-- RF-05: Añadir una película al catálogo con un género y un artista
-- (una película debe tener al menos un género y un artista, RI-002 y RI-003)
CREATE OR REPLACE PROCEDURE crear_pelicula(
    IN p_titulo VARCHAR(255),
    IN p_argumento TEXT,
    IN p_duracion INT,
    IN p_clasificacionEdad VARCHAR(5),
    IN p_genero VARCHAR(50),
    IN p_artistaId INT
)
BEGIN
    DECLARE v_peliculaId INT;

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Iniciar transacción
    START TRANSACTION;

    INSERT INTO Peliculas (titulo, argumento, duracion, clasificacionEdad)
    VALUES (p_titulo, p_argumento, p_duracion, p_clasificacionEdad);

    SET v_peliculaId = LAST_INSERT_ID();

    INSERT INTO PeliculasGeneros (peliculaId, genero)
    VALUES (v_peliculaId, p_genero);

    INSERT INTO Participaciones (peliculaId, artistaId)
    VALUES (v_peliculaId, p_artistaId);

    -- Confirmar transacción
    COMMIT;
END//

-- RF-06: Eliminar una película del catálogo
-- RN-008: no se puede si tiene sesiones programadas
CREATE OR REPLACE PROCEDURE eliminar_pelicula(
    IN p_peliculaId INT
)
BEGIN
    IF NOT EXISTS (SELECT * FROM Peliculas WHERE id = p_peliculaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-06: La película no existe.';
    END IF;

    IF EXISTS (SELECT * FROM Sesiones WHERE peliculaId = p_peliculaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-008: La película tiene sesiones programadas.';
    END IF;

    -- Sus géneros, participaciones y valoraciones se borran en cascada
    DELETE FROM Peliculas WHERE id = p_peliculaId;
END//


-- ============================================================
-- GESTIÓN DE ENTRADAS (RF-07, RF-08, RF-09)
-- ============================================================

-- RF-08: Reservar butacas de una sesión. Se hace en dos pasos:
--   1. crear_reserva crea la reserva (Pendiente) y devuelve su id y su código
--   2. anadir_butaca_reserva se llama una vez por cada butaca elegida,
--      así se pueden reservar butacas de filas distintas
-- RN-009 se comprueba en los triggers validar_nueva_reserva y validar_butaca_reserva.

-- RF-08 (paso 1): Crear la reserva
CREATE OR REPLACE PROCEDURE crear_reserva(
    IN p_usuarioId INT,
    IN p_sesionId INT,
    OUT p_reservaId INT,
    OUT p_codigo VARCHAR(20)
)
BEGIN
    -- Código de reserva: RES- seguido del siguiente número (RES-00001, RES-00002...)
    SELECT CONCAT('RES-', LPAD(COALESCE(MAX(id), 0) + 1, 5, '0')) INTO p_codigo
    FROM Reservas;

    INSERT INTO Reservas (codigo, usuarioId, sesionId)
    VALUES (p_codigo, p_usuarioId, p_sesionId);

    SET p_reservaId = LAST_INSERT_ID();
END//

-- RF-08 (paso 2): Añadir una butaca (fila y número) a la reserva
CREATE OR REPLACE PROCEDURE anadir_butaca_reserva(
    IN p_reservaId INT,
    IN p_fila INT,
    IN p_numero INT
)
BEGIN
    DECLARE v_butacaId INT;

    -- Buscar la butaca en la sala de la sesión de la reserva
    SELECT b.id INTO v_butacaId
    FROM Reservas r
    JOIN Sesiones s ON r.sesionId = s.id
    JOIN Butacas b ON s.salaId = b.salaId
    WHERE r.id = p_reservaId
    AND b.fila = p_fila
    AND b.numero = p_numero;

    IF v_butacaId IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: La butaca no existe en la sala de la sesión.';
    END IF;

    INSERT INTO ReservaButacas (reservaId, butacaId)
    VALUES (p_reservaId, v_butacaId);
END//

-- RF-08: Pagar una reserva (pasa de Pendiente a Pagada)
CREATE OR REPLACE PROCEDURE pagar_reserva(
    IN p_reservaId INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);

    SELECT estado INTO v_estado
    FROM Reservas
    WHERE id = p_reservaId;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: La reserva no existe.';
    END IF;

    IF v_estado <> 'PENDIENTE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: Solo se pueden pagar reservas pendientes.';
    END IF;

    -- RI-007: una reserva incluye al menos una butaca
    IF NOT EXISTS (SELECT * FROM ReservaButacas WHERE reservaId = p_reservaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-08: La reserva no tiene ninguna butaca.';
    END IF;

    UPDATE Reservas SET estado = 'PAGADA' WHERE id = p_reservaId;
END//

-- RF-09: Cancelar una reserva
-- RN-003 (2 horas de antelación) se comprueba en el trigger validar_cambio_estado_reserva.
-- Las butacas quedan libres porque solo cuentan las reservas no canceladas.
CREATE OR REPLACE PROCEDURE cancelar_reserva(
    IN p_reservaId INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);

    SELECT estado INTO v_estado
    FROM Reservas
    WHERE id = p_reservaId;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-09: La reserva no existe.';
    END IF;

    IF v_estado = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-09: La reserva ya está cancelada.';
    END IF;

    UPDATE Reservas SET estado = 'CANCELADA' WHERE id = p_reservaId;
END//


-- ============================================================
-- GESTIÓN DE SALAS (RF-10, RF-11, RF-12)
-- ============================================================

-- RF-11: Añadir una sala con sus butacas (p_filas filas de p_butacasPorFila butacas)
-- RN-006 (no superar la capacidad) se comprueba en el trigger aforo_sala_butacas
CREATE OR REPLACE PROCEDURE crear_sala(
    IN p_numero INT,
    IN p_capacidad INT,
    IN p_tipoPantalla VARCHAR(255),
    IN p_filas INT,
    IN p_butacasPorFila INT
)
BEGIN
    DECLARE v_salaId INT;
    DECLARE v_fila INT DEFAULT 1;
    DECLARE v_numero INT;

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- RI-004: una sala tiene al menos una butaca
    IF p_filas < 1 OR p_butacasPorFila < 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-11: La sala debe tener al menos una butaca.';
    END IF;

    -- Iniciar transacción
    START TRANSACTION;

    INSERT INTO Salas (numero, capacidad, tipoPantalla)
    VALUES (p_numero, p_capacidad, p_tipoPantalla);

    SET v_salaId = LAST_INSERT_ID();

    WHILE v_fila <= p_filas DO
        SET v_numero = 1;
        WHILE v_numero <= p_butacasPorFila DO
            INSERT INTO Butacas (salaId, fila, numero)
            VALUES (v_salaId, v_fila, v_numero);
            SET v_numero = v_numero + 1;
        END WHILE;
        SET v_fila = v_fila + 1;
    END WHILE;

    -- Confirmar transacción
    COMMIT;
END//

-- RF-12: Eliminar una sala
-- RN-008: no se puede si tiene sesiones programadas
CREATE OR REPLACE PROCEDURE eliminar_sala(
    IN p_salaId INT
)
BEGIN
    IF NOT EXISTS (SELECT * FROM Salas WHERE id = p_salaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-12: La sala no existe.';
    END IF;

    IF EXISTS (SELECT * FROM Sesiones WHERE salaId = p_salaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-008: La sala tiene sesiones programadas.';
    END IF;

    -- Sus butacas se borran en cascada
    DELETE FROM Salas WHERE id = p_salaId;
END//


-- ============================================================
-- GESTIÓN DE VALORACIONES (RF-13, RF-14, RF-15)
-- ============================================================

-- RF-14: Añadir una valoración
-- RN-005 la comprueba el CHECK de la tabla y que sea un espectador el trigger valoracion_solo_espectadores
CREATE OR REPLACE PROCEDURE crear_valoracion(
    IN p_usuarioId INT,
    IN p_peliculaId INT,
    IN p_puntuacion INT,
    IN p_comentario TEXT
)
BEGIN
    -- RI-008: un espectador solo puede valorar una vez cada película
    IF EXISTS (SELECT * FROM Valoraciones WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-14: El espectador ya ha valorado esta película.';
    END IF;

    INSERT INTO Valoraciones (usuarioId, peliculaId, puntuacion, comentario)
    VALUES (p_usuarioId, p_peliculaId, p_puntuacion, p_comentario);
END//

-- RF-15: Eliminar una valoración propia
CREATE OR REPLACE PROCEDURE eliminar_valoracion(
    IN p_usuarioId INT,
    IN p_peliculaId INT
)
BEGIN
    IF NOT EXISTS (SELECT * FROM Valoraciones WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RF-15: El espectador no ha valorado esta película.';
    END IF;

    DELETE FROM Valoraciones
    WHERE usuarioId = p_usuarioId AND peliculaId = p_peliculaId;
END//

DELIMITER ;
