DROP PROCEDURE IF EXISTS registrar_espectador;
DROP FUNCTION IF EXISTS calcular_nota_media;
DROP FUNCTION IF EXISTS calcular_butacas_disponibles;
DROP FUNCTION IF EXISTS calcular_precio_reserva;
DROP PROCEDURE IF EXISTS validar_sesion;
DROP PROCEDURE IF EXISTS crear_sesion;
DROP PROCEDURE IF EXISTS eliminar_sesion;
DROP PROCEDURE IF EXISTS crear_pelicula;
DROP PROCEDURE IF EXISTS eliminar_pelicula;
DROP PROCEDURE IF EXISTS crear_reserva;
DROP PROCEDURE IF EXISTS anadir_butaca_reserva;
DROP PROCEDURE IF EXISTS pagar_reserva;
DROP PROCEDURE IF EXISTS cancelar_reserva;
DROP PROCEDURE IF EXISTS crear_sala;
DROP PROCEDURE IF EXISTS eliminar_sala;
DROP PROCEDURE IF EXISTS crear_valoracion;
DROP PROCEDURE IF EXISTS eliminar_valoracion;

DELIMITER //

-- Requisitos de información

-- RI-001: Registrar un espectador (se crea en Usuarios y en Espectadores)
CREATE PROCEDURE registrar_espectador(
    IN p_email VARCHAR(255),
    IN p_contrasena VARCHAR(255),
    IN p_nombre VARCHAR(255),
    IN p_apellido VARCHAR(255),
    IN p_fechaNacimiento DATE
)
BEGIN
    DECLARE v_usuarioId INT;

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al registrar el espectador';
    END;

    -- Iniciar transacción
    START TRANSACTION;

    -- Crear el usuario
    INSERT INTO Usuarios (email, contraseña, nombre, apellido, fechaNacimiento)
    VALUES (p_email, p_contrasena, p_nombre, p_apellido, p_fechaNacimiento);

    SET v_usuarioId = LAST_INSERT_ID();

    -- Crear el espectador
    INSERT INTO Espectadores (usuarioId)
    VALUES (v_usuarioId);

    -- Confirmar transacción
    COMMIT;
END//

-- RI-002: Atributo derivado Pelicula./notaMedia
CREATE FUNCTION calcular_nota_media(p_peliculaId INT)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE notaMedia DECIMAL(10, 2);

    -- Calcular la media de las puntuaciones (NULL si no tiene valoraciones)
    SELECT AVG(puntuacion) INTO notaMedia
    FROM Valoraciones
    WHERE peliculaId = p_peliculaId;

    RETURN notaMedia;
END//

-- RI-006: Atributo derivado Sesion./butacasDisponibles
CREATE FUNCTION calcular_butacas_disponibles(p_sesionId INT)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE totalButacas INT;
    DECLARE butacasOcupadas INT;

    -- Obtener el número de butacas de la sala de la sesión
    SELECT COUNT(*) INTO totalButacas
    FROM Butacas b
    JOIN Sesiones s ON b.salaId = s.salaId
    WHERE s.id = p_sesionId;

    -- Obtener el número de butacas en reservas no canceladas de la sesión
    SELECT COUNT(*) INTO butacasOcupadas
    FROM ReservaButacas rb
    JOIN Reservas r ON rb.reservaId = r.id
    WHERE r.sesionId = p_sesionId
    AND r.estado <> 'CANCELADA';

    RETURN totalButacas - butacasOcupadas;
END//

-- RI-007 y RN-004: Atributo derivado Reserva./precio con el descuento de grupo
CREATE FUNCTION calcular_precio_reserva(p_reservaId INT)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE numeroButacas INT;
    DECLARE precioSesion DECIMAL(10, 2);
    DECLARE precioTotal DECIMAL(10, 2);

    -- Obtener el número de butacas de la reserva
    SELECT COUNT(*) INTO numeroButacas
    FROM ReservaButacas
    WHERE reservaId = p_reservaId;

    -- Obtener el precio de la sesión de la reserva
    SELECT s.precio INTO precioSesion
    FROM Reservas r
    JOIN Sesiones s ON r.sesionId = s.id
    WHERE r.id = p_reservaId;

    -- Calcular el precio total
    SET precioTotal = numeroButacas * precioSesion;

    -- RN-004: descuento del 10 % si la reserva incluye 4 o más butacas
    IF numeroButacas >= 4 THEN
        SET precioTotal = precioTotal * 0.90;
    END IF;

    RETURN precioTotal;
END//

-- Reglas de negocio

-- RN-001 y RN-002: Comprobaciones de una sesión (lo usan los triggers de Sesiones).
-- p_sesionId es el id de la sesión que se modifica (0 si es nueva) para no compararla consigo misma.
CREATE PROCEDURE validar_sesion(
    IN p_salaId INT,
    IN p_peliculaId INT,
    IN p_fechaHora DATETIME,
    IN p_sesionId INT
)
BEGIN
    DECLARE v_duracion INT;
    DECLARE v_fin DATETIME;
    DECLARE v_numeroSesiones INT;

    -- Obtener la duración de la película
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
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La sala ya tiene otra sesión en ese horario (RN-001).';
    END IF;

    -- RN-002: una película no puede tener más de 4 sesiones el mismo día
    SELECT COUNT(*) INTO v_numeroSesiones
    FROM Sesiones
    WHERE peliculaId = p_peliculaId
    AND DATE(fechaHora) = DATE(p_fechaHora)
    AND id <> p_sesionId;

    IF v_numeroSesiones >= 4 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La película ya tiene 4 sesiones ese día (RN-002).';
    END IF;
END//

-- Requisitos funcionales

-- RF-02: Añadir una sesión a la cartelera
CREATE PROCEDURE crear_sesion(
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
-- RN-007: no se puede si tiene reservas pendientes o pagadas. Las reservas canceladas
-- se borran antes porque si no la FK de Reservas no deja borrar la sesión.
CREATE PROCEDURE eliminar_sesion(
    IN p_sesionId INT
)
BEGIN
    DECLARE v_reservasActivas INT;

    -- Contar las reservas pendientes o pagadas de la sesión
    SELECT COUNT(*) INTO v_reservasActivas
    FROM Reservas
    WHERE sesionId = p_sesionId
    AND estado IN ('PENDIENTE', 'PAGADA');

    IF v_reservasActivas > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La sesión tiene reservas pendientes o pagadas (RN-007).';
    END IF;

    -- Borrar las reservas canceladas y la sesión
    DELETE FROM Reservas WHERE sesionId = p_sesionId AND estado = 'CANCELADA';
    DELETE FROM Sesiones WHERE id = p_sesionId;
END//

-- RF-05: Añadir una película al catálogo con un género y un artista (RI-002 y RI-003)
CREATE PROCEDURE crear_pelicula(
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
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al crear la película';
    END;

    -- Iniciar transacción
    START TRANSACTION;

    -- Crear la película
    INSERT INTO Peliculas (titulo, argumento, duracion, clasificacionEdad)
    VALUES (p_titulo, p_argumento, p_duracion, p_clasificacionEdad);

    SET v_peliculaId = LAST_INSERT_ID();

    -- Añadir el género
    INSERT INTO PeliculasGeneros (peliculaId, genero)
    VALUES (v_peliculaId, p_genero);

    -- Añadir el artista
    INSERT INTO Participaciones (peliculaId, artistaId)
    VALUES (v_peliculaId, p_artistaId);

    -- Confirmar transacción
    COMMIT;
END//

-- RF-06: Eliminar una película del catálogo
-- RN-008: no se puede si tiene sesiones programadas
CREATE PROCEDURE eliminar_pelicula(
    IN p_peliculaId INT
)
BEGIN
    DECLARE v_numeroSesiones INT;

    -- Contar las sesiones de la película
    SELECT COUNT(*) INTO v_numeroSesiones
    FROM Sesiones
    WHERE peliculaId = p_peliculaId;

    IF v_numeroSesiones > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La película tiene sesiones programadas (RN-008).';
    END IF;

    -- Borrar la película (sus géneros, participaciones y valoraciones se borran en cascada)
    DELETE FROM Peliculas WHERE id = p_peliculaId;
END//

-- RF-08: Reservar butacas de una sesión (paso 1: crear la reserva)
-- Después se llama a anadir_butaca_reserva por cada butaca, así se pueden elegir butacas de filas distintas
CREATE PROCEDURE crear_reserva(
    IN p_espectadorId INT,
    IN p_sesionId INT,
    OUT p_reservaId INT,
    OUT p_codigoReserva VARCHAR(20)
)
BEGIN
    -- Generar el código de reserva (RES-00001, RES-00002...)
    SELECT CONCAT('RES-', LPAD(COALESCE(MAX(id), 0) + 1, 5, '0')) INTO p_codigoReserva
    FROM Reservas;

    -- Crear la reserva
    INSERT INTO Reservas (codigoReserva, fechaCompra, espectadorId, sesionId)
    VALUES (p_codigoReserva, NOW(), p_espectadorId, p_sesionId);

    SET p_reservaId = LAST_INSERT_ID();
END//

-- RF-08: Reservar butacas de una sesión (paso 2: añadir una butaca a la reserva)
CREATE PROCEDURE anadir_butaca_reserva(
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
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La butaca no existe en la sala de la sesión.';
    END IF;

    -- Añadir la butaca a la reserva
    INSERT INTO ReservaButacas (reservaId, butacaId)
    VALUES (p_reservaId, v_butacaId);
END//

-- RF-08: Pagar una reserva (pasa de PENDIENTE a PAGADA)
CREATE PROCEDURE pagar_reserva(
    IN p_reservaId INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_numeroButacas INT;

    SELECT estado INTO v_estado
    FROM Reservas
    WHERE id = p_reservaId;

    IF v_estado IS NULL OR v_estado <> 'PENDIENTE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden pagar reservas pendientes.';
    END IF;

    -- RI-007: una reserva incluye al menos una butaca
    SELECT COUNT(*) INTO v_numeroButacas
    FROM ReservaButacas
    WHERE reservaId = p_reservaId;

    IF v_numeroButacas = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La reserva no tiene ninguna butaca.';
    END IF;

    UPDATE Reservas SET estado = 'PAGADA' WHERE id = p_reservaId;
END//

-- RF-09: Cancelar una reserva (RN-003 se comprueba en el trigger validar_cambio_estado_reserva)
CREATE PROCEDURE cancelar_reserva(
    IN p_reservaId INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);

    SELECT estado INTO v_estado
    FROM Reservas
    WHERE id = p_reservaId;

    IF v_estado IS NULL OR v_estado = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La reserva no existe o ya está cancelada.';
    END IF;

    UPDATE Reservas SET estado = 'CANCELADA' WHERE id = p_reservaId;
END//

-- RF-11: Añadir una sala con sus butacas (p_filas filas de p_butacasPorFila butacas)
-- RN-006 (no superar la capacidad) se comprueba en el trigger aforo_sala_butacas
CREATE PROCEDURE crear_sala(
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
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error al crear la sala';
    END;

    -- Iniciar transacción
    START TRANSACTION;

    -- Crear la sala
    INSERT INTO Salas (numero, capacidad, tipoPantalla)
    VALUES (p_numero, p_capacidad, p_tipoPantalla);

    SET v_salaId = LAST_INSERT_ID();

    -- Crear las butacas fila a fila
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
CREATE PROCEDURE eliminar_sala(
    IN p_salaId INT
)
BEGIN
    DECLARE v_numeroSesiones INT;

    -- Contar las sesiones de la sala
    SELECT COUNT(*) INTO v_numeroSesiones
    FROM Sesiones
    WHERE salaId = p_salaId;

    IF v_numeroSesiones > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La sala tiene sesiones programadas (RN-008).';
    END IF;

    -- Borrar la sala (sus butacas se borran en cascada)
    DELETE FROM Salas WHERE id = p_salaId;
END//

-- RF-14: Añadir una valoración (RN-005 la comprueba el CHECK de la tabla)
CREATE PROCEDURE crear_valoracion(
    IN p_espectadorId INT,
    IN p_peliculaId INT,
    IN p_puntuacion DECIMAL(10, 2),
    IN p_comentario TEXT
)
BEGIN
    DECLARE v_numeroValoraciones INT;

    -- RN-005: la puntuación debe ser un número entero (si no, 3.5 se redondearía a 4)
    IF p_puntuacion <> FLOOR(p_puntuacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La puntuación debe ser un número entero de 0 a 5 (RN-005).';
    END IF;

    -- RI-008: un espectador solo puede valorar una vez cada película
    SELECT COUNT(*) INTO v_numeroValoraciones
    FROM Valoraciones
    WHERE espectadorId = p_espectadorId
    AND peliculaId = p_peliculaId;

    IF v_numeroValoraciones > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El espectador ya ha valorado esta película.';
    END IF;

    INSERT INTO Valoraciones (puntuacion, comentario, fecha, espectadorId, peliculaId)
    VALUES (p_puntuacion, p_comentario, NOW(), p_espectadorId, p_peliculaId);
END//

-- RF-15: Eliminar una valoración propia
CREATE PROCEDURE eliminar_valoracion(
    IN p_espectadorId INT,
    IN p_peliculaId INT
)
BEGIN
    DELETE FROM Valoraciones
    WHERE espectadorId = p_espectadorId
    AND peliculaId = p_peliculaId;
END//

DELIMITER ;
