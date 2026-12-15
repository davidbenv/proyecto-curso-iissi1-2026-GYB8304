-- Script de inserción de datos de prueba
-- Los datos coinciden con los escenarios de prueba del README.
-- Las sesiones se crean a partir de la fecha actual para que siempre sean futuras y se puedan reservar.

-- Insertar datos en la tabla Usuarios
INSERT INTO Usuarios (email, contraseña, nombre, apellido, fechaNacimiento, rol) VALUES
('admin@cine.es', 'admin1234', 'Laura', 'Gómez', '1985-04-12', 'ADMINISTRADOR'),       -- 1: Administrador
('mclovin@gmail.com', 'mclovin1234', 'McLovin', 'Fogell', '1991-06-03', 'ESPECTADOR'), -- 2: Espectador
('johncena@gmail.com', 'john1234', 'John', 'Cena', '1977-04-23', 'ESPECTADOR'),        -- 3: Espectador
('ana@gmail.com', 'ana1234', 'Ana', 'Martín', '1998-11-30', 'ESPECTADOR');             -- 4: Espectador

-- Insertar datos en la tabla Artistas
INSERT INTO Artistas (nombre, apellido, nacionalidad) VALUES
('Christopher', 'Nolan', 'Británica'),       -- 1
('Leonardo', 'DiCaprio', 'Estadounidense'),  -- 2
('Tom', 'Hanks', 'Estadounidense'),          -- 3
('Joaquin', 'Phoenix', 'Estadounidense'),    -- 4
('Jonah', 'Hill', 'Estadounidense');         -- 5

-- Insertar datos en la tabla Peliculas
INSERT INTO Peliculas (titulo, argumento, duracion, clasificacionEdad) VALUES
('Inception', 'Extracción de secretos a través de sueños.', 148, '+12'),                     -- 1
('Toy Story', 'Los juguetes de Andy cobran vida cuando nadie los ve.', 81, 'TP'),            -- 2
('Superbad', 'Dos amigos intentan conseguir alcohol para una fiesta.', 113, '+16'),          -- 3
('Joker', 'Un humorista fracasado se convierte en un criminal en Gotham.', 122, '+16');      -- 4

-- Insertar datos en la tabla PeliculasGeneros (cada película tiene al menos un género)
INSERT INTO PeliculasGeneros (peliculaId, genero) VALUES
(1, 'CIENCIA_FICCION'),  -- Inception
(1, 'ACCION'),           -- Inception
(2, 'ANIMACION'),        -- Toy Story
(2, 'COMEDIA'),          -- Toy Story
(3, 'COMEDIA'),          -- Superbad
(4, 'DRAMA');            -- Joker

-- Insertar datos en la tabla Participaciones (cada película tiene al menos un artista)
INSERT INTO Participaciones (peliculaId, artistaId) VALUES
(1, 1),  -- Inception: Christopher Nolan
(1, 2),  -- Inception: Leonardo DiCaprio
(2, 3),  -- Toy Story: Tom Hanks
(3, 5),  -- Superbad: Jonah Hill
(4, 4);  -- Joker: Joaquin Phoenix

-- Insertar las salas con sus butacas (RF-11)
-- Las butacas se numeran por filas: en la Sala 1 la butaca de la fila F y número N tiene id (F - 1) * 10 + N
CALL crear_sala(1, 100, 'IMAX 3D', 10, 10);  -- Sala 1: 10 filas x 10 butacas (butacas 1 a 100)
CALL crear_sala(2, 60, '2D', 6, 10);         -- Sala 2: 6 filas x 10 butacas (butacas 101 a 160)
CALL crear_sala(3, 40, '3D', 4, 10);         -- Sala 3: 4 filas x 10 butacas (butacas 161 a 200), sin sesiones

-- Insertar datos en la tabla Sesiones (dentro de 7 y 8 días)
INSERT INTO Sesiones (peliculaId, salaId, fechaHora, precio) VALUES
(1, 1, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '18:00:00'), 10.00),  -- 1: Inception, Sala 1
(2, 1, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '21:00:00'), 7.00),   -- 2: Toy Story, Sala 1
(3, 2, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '19:00:00'), 8.00),   -- 3: Superbad, Sala 2
(1, 2, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 8 DAY), '17:00:00'), 11.00),  -- 4: Inception, Sala 2
(4, 2, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 8 DAY), '20:00:00'), 8.50);   -- 5: Joker, Sala 2

-- Insertar datos en la tabla Reservas (el trigger las crea como Pendiente)
INSERT INTO Reservas (codigo, usuarioId, sesionId) VALUES
('RES-00001', 2, 1),  -- 1: McLovin, Inception en la Sala 1 (escenario 1)
('RES-00002', 4, 1),  -- 2: Ana, Inception en la Sala 1
('RES-00003', 3, 3);  -- 3: John, Superbad en la Sala 2

-- Insertar datos en la tabla ReservaButacas
INSERT INTO ReservaButacas (reservaId, butacaId) VALUES
(1, 1),    -- Reserva 1: fila 1, número 1
(1, 2),    -- Reserva 1: fila 1, número 2
(1, 3),    -- Reserva 1: fila 1, número 3
(1, 4),    -- Reserva 1: fila 1, número 4
(2, 15),   -- Reserva 2: fila 2, número 5
(2, 25),   -- Reserva 2: fila 3, número 5 (butacas de filas distintas)
(3, 121),  -- Reserva 3: fila 3, número 1 de la Sala 2
(3, 122);  -- Reserva 3: fila 3, número 2 de la Sala 2

-- McLovin paga su reserva: 4 x 10,00 = 40,00 - 10 % = 36,00 (RN-004)
UPDATE Reservas SET estado = 'PAGADA' WHERE id = 1;

-- John cancela su reserva
UPDATE Reservas SET estado = 'CANCELADA' WHERE id = 3;

-- Insertar datos en la tabla Valoraciones
INSERT INTO Valoraciones (usuarioId, peliculaId, puntuacion, comentario) VALUES
(2, 1, 5, '¡Una obra maestra!'),            -- McLovin valora Inception (escenario 2)
(3, 1, 4, 'Muy buena pero algo confusa.'),  -- John valora Inception (escenario 2)
(4, 2, 5, NULL);                            -- Ana valora Toy Story sin comentario

-- Comprobación de los atributos derivados
SELECT calcular_precio_reserva(1) AS precioReserva1;           -- 36.00
SELECT calcular_butacas_disponibles(1) AS disponiblesSesion1;  -- 94 (100 - 4 - 2)
SELECT calcular_nota_media(1) AS notaMediaInception;           -- 4.50
SELECT calcular_nota_media(4) AS notaMediaJoker;               -- NULL (sin valoraciones)


-- ============================================================
-- CASOS DE PRUEBA DE LAS REGLAS DE NEGOCIO (deben dar error)
-- Quitar el comentario de cada caso para probarlo.
-- ============================================================

-- RN-001: Toy Story en la Sala 1 a las 20:00 se solapa con Inception (18:00 + 148 min + 15 min = 20:43)
-- CALL crear_sesion(2, 1, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '20:00:00'), 7.00);

-- RN-002: Quinta sesión de Superbad el mismo día (las tres primeras se crean bien)
-- CALL crear_sesion(3, 3, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '10:00:00'), 8.00);
-- CALL crear_sesion(3, 3, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '13:00:00'), 8.00);
-- CALL crear_sesion(3, 3, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '16:00:00'), 8.00);
-- CALL crear_sesion(3, 3, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY), '22:00:00'), 8.00);

-- RN-003: Cancelar una reserva de una sesión que empieza dentro de 1 hora
-- CALL crear_sesion(4, 3, DATE_ADD(NOW(), INTERVAL 1 HOUR), 8.00);
-- CALL crear_reserva(4, LAST_INSERT_ID(), @reservaPrueba, @codigoPrueba);
-- CALL anadir_butaca_reserva(@reservaPrueba, 1, 1);
-- CALL cancelar_reserva(@reservaPrueba);

-- RN-005: Puntuación mayor que 5
-- CALL crear_valoracion(4, 1, 6, 'Prueba');

-- RN-006: Añadir una butaca a la Sala 1, que ya tiene 100 (su capacidad)
-- INSERT INTO Butacas (salaId, fila, numero) VALUES (1, 11, 1);

-- RN-007: Eliminar la sesión 1, que tiene reservas pendientes y pagadas
-- CALL eliminar_sesion(1);

-- RN-008: Eliminar Inception, que tiene sesiones programadas
-- CALL eliminar_pelicula(1);

-- RN-009: Reservar la butaca de la fila 1, número 1 de la sesión 1, que ya está reservada
-- CALL crear_reserva(3, 1, @reservaPrueba, @codigoPrueba);
-- CALL anadir_butaca_reserva(@reservaPrueba, 1, 1);

-- RI-008: John intenta valorar Inception por segunda vez
-- CALL crear_valoracion(3, 1, 3, 'Otra vez');

-- RF-08: El administrador intenta hacer una reserva
-- CALL crear_reserva(1, 1, @reservaPrueba, @codigoPrueba);
