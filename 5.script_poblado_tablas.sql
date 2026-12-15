-- =============================================================
-- 5. SCRIPT DE POBLADO DE TABLAS (datos de prueba)
-- Los datos coinciden con los escenarios de prueba del README.
-- Las sesiones se crean a partir de la fecha actual para que siempre
-- sean futuras y se puedan reservar.
-- =============================================================

USE cine;

-- -------------------------------------------------------------
-- Usuarios (RI-001)
-- -------------------------------------------------------------
INSERT INTO Usuarios(email, password, nombre, apellido, fechaNacimiento, rol) VALUES
  ('admin@cine.es',      'admin1234',   'Laura',   'Gómez',  '1985-04-12', 'ADMINISTRADOR'),  -- id 1
  ('mclovin@gmail.com',  'mclovin1234', 'McLovin', 'Fogell', '1991-06-03', 'ESPECTADOR'),     -- id 2
  ('johncena@gmail.com', 'john1234',    'John',    'Cena',   '1977-04-23', 'ESPECTADOR'),     -- id 3
  ('ana@gmail.com',      'ana1234',     'Ana',     'Martín', '1998-11-30', 'ESPECTADOR');     -- id 4

-- -------------------------------------------------------------
-- Artistas (RI-003)
-- -------------------------------------------------------------
INSERT INTO Artistas(nombre, apellido, nacionalidad) VALUES
  ('Christopher', 'Nolan',    'Británica'),       -- id 1
  ('Leonardo',    'DiCaprio', 'Estadounidense'),  -- id 2
  ('Tom',         'Hanks',    'Estadounidense'),  -- id 3
  ('Joaquin',     'Phoenix',  'Estadounidense'),  -- id 4
  ('Jonah',       'Hill',     'Estadounidense');  -- id 5

-- -------------------------------------------------------------
-- Películas (RF-05): cada una con un género y un artista
-- -------------------------------------------------------------
CALL sp_crear_pelicula('Inception', 'Extracción de secretos a través de sueños.',
                       148, '+12', 'Ciencia ficción', 2);                          -- id 1
CALL sp_crear_pelicula('Toy Story', 'Los juguetes de Andy cobran vida cuando nadie los ve.',
                       81, 'TP', 'Animación', 3);                                  -- id 2
CALL sp_crear_pelicula('Superbad', 'Dos amigos intentan conseguir alcohol para una fiesta.',
                       113, '+16', 'Comedia', 5);                                  -- id 3
CALL sp_crear_pelicula('Joker', 'Un humorista fracasado se convierte en un criminal en Gotham.',
                       122, '+16', 'Drama', 4);                                    -- id 4

-- Más géneros y artistas para algunas películas
INSERT INTO PeliculasGeneros(peliculaId, genero) VALUES
  (1, 'Acción'),
  (2, 'Comedia');

INSERT INTO Participaciones(peliculaId, artistaId) VALUES
  (1, 1);

-- -------------------------------------------------------------
-- Salas con sus butacas (RF-11)
-- -------------------------------------------------------------
CALL sp_crear_sala(1, 100, 'IMAX 3D', 10, 10);   -- id 1: 10 filas x 10 butacas
CALL sp_crear_sala(2, 60,  '2D',      6,  10);   -- id 2: 6 filas x 10 butacas
CALL sp_crear_sala(3, 40,  '3D',      4,  10);   -- id 3: sin sesiones (para probar RF-12)

-- -------------------------------------------------------------
-- Sesiones (RF-02). @dia = dentro de 7 días
-- -------------------------------------------------------------
SET @dia = CURDATE() + INTERVAL 7 DAY;

CALL sp_crear_sesion(1, 1, TIMESTAMP(@dia, '18:00:00'), 10.00);                     -- id 1: Inception, Sala 1
CALL sp_crear_sesion(2, 1, TIMESTAMP(@dia, '21:00:00'), 7.00);                      -- id 2: Toy Story, Sala 1
CALL sp_crear_sesion(3, 2, TIMESTAMP(@dia, '19:00:00'), 8.00);                      -- id 3: Superbad, Sala 2
CALL sp_crear_sesion(1, 2, TIMESTAMP(@dia + INTERVAL 1 DAY, '17:00:00'), 11.00);    -- id 4: Inception, Sala 2
CALL sp_crear_sesion(4, 2, TIMESTAMP(@dia + INTERVAL 1 DAY, '20:00:00'), 8.50);     -- id 5: Joker, Sala 2

-- -------------------------------------------------------------
-- Reservas (RF-08 y RF-09)
-- -------------------------------------------------------------

-- Escenario 1: McLovin reserva 4 butacas (fila 1, números 1 a 4) de la
-- sesión 1 y la paga. Precio: 4 x 10,00 = 40,00 - 10 % = 36,00 (RN-004)
CALL sp_crear_reserva(2, 1, @reserva1, @codigo1);
CALL sp_anadir_butaca_reserva(@reserva1, 1, 1);
CALL sp_anadir_butaca_reserva(@reserva1, 1, 2);
CALL sp_anadir_butaca_reserva(@reserva1, 1, 3);
CALL sp_anadir_butaca_reserva(@reserva1, 1, 4);
CALL sp_pagar_reserva(@reserva1);

-- Ana reserva 2 butacas de filas distintas de la misma sesión y la deja pendiente
CALL sp_crear_reserva(4, 1, @reserva2, @codigo2);
CALL sp_anadir_butaca_reserva(@reserva2, 2, 5);
CALL sp_anadir_butaca_reserva(@reserva2, 3, 5);

-- John reserva 2 butacas de Superbad y después la cancela
CALL sp_crear_reserva(3, 3, @reserva3, @codigo3);
CALL sp_anadir_butaca_reserva(@reserva3, 3, 1);
CALL sp_anadir_butaca_reserva(@reserva3, 3, 2);
CALL sp_cancelar_reserva(@reserva3);

-- -------------------------------------------------------------
-- Valoraciones (RF-14)
-- -------------------------------------------------------------

-- Escenario 2: McLovin y John valoran Inception (nota media 4,5)
CALL sp_crear_valoracion(2, 1, 5, '¡Una obra maestra!');
CALL sp_crear_valoracion(3, 1, 4, 'Muy buena pero algo confusa.');
CALL sp_crear_valoracion(4, 2, 5, NULL);

-- -------------------------------------------------------------
-- Comprobaciones de los atributos derivados
-- -------------------------------------------------------------
SELECT fn_precio_reserva(1)      AS precioReserva1;      -- 36.00
SELECT fn_butacas_disponibles(1) AS disponiblesSesion1;  -- 94 (100 - 4 - 2)
SELECT fn_nota_media(1)          AS notaMediaInception;  -- 4.50
SELECT fn_nota_media(4)          AS notaMediaJoker;      -- NULL (sin valoraciones)


-- =============================================================
-- PRUEBAS DE LAS REGLAS DE NEGOCIO (deben dar error)
-- Quitar el comentario de cada línea para probarla.
-- =============================================================

-- RN-001: Toy Story en la Sala 1 a las 20:00 se solapa con Inception (18:00 + 148 min + 15 min = 20:43)
-- CALL sp_crear_sesion(2, 1, TIMESTAMP(@dia, '20:00:00'), 7.00);

-- RN-002: quinta sesión de Superbad el mismo día
-- CALL sp_crear_sesion(3, 3, TIMESTAMP(@dia, '10:00:00'), 8.00);
-- CALL sp_crear_sesion(3, 3, TIMESTAMP(@dia, '13:00:00'), 8.00);
-- CALL sp_crear_sesion(3, 3, TIMESTAMP(@dia, '16:00:00'), 8.00);
-- CALL sp_crear_sesion(3, 3, TIMESTAMP(@dia, '22:00:00'), 8.00);   -- esta es la quinta y falla

-- RN-003: cancelar una reserva de una sesión que empieza dentro de 1 hora
-- CALL sp_crear_sesion(4, 3, NOW() + INTERVAL 1 HOUR, 8.00);
-- CALL sp_crear_reserva(4, LAST_INSERT_ID(), @reservaPrueba, @codigoPrueba);
-- CALL sp_anadir_butaca_reserva(@reservaPrueba, 1, 1);
-- CALL sp_cancelar_reserva(@reservaPrueba);

-- RN-005: puntuación mayor que 5
-- CALL sp_crear_valoracion(4, 1, 6, 'Prueba');

-- RN-006: añadir una butaca a la Sala 1, que ya tiene 100 (su capacidad)
-- INSERT INTO Butacas(salaId, fila, numero) VALUES (1, 11, 1);

-- RN-007: eliminar la sesión 1, que tiene reservas pendientes y pagadas
-- CALL sp_eliminar_sesion(1);

-- RN-008: eliminar Inception, que tiene sesiones programadas
-- CALL sp_eliminar_pelicula(1);

-- RN-009: reservar la butaca fila 1 número 1 de la sesión 1, que ya está reservada
-- CALL sp_crear_reserva(3, 1, @reservaPrueba, @codigoPrueba);
-- CALL sp_anadir_butaca_reserva(@reservaPrueba, 1, 1);

-- RI-008: John intenta valorar Inception por segunda vez
-- CALL sp_crear_valoracion(3, 1, 3, 'Otra vez');

-- Solo los espectadores pueden reservar: el administrador intenta reservar
-- CALL sp_crear_reserva(1, 1, @reservaPrueba, @codigoPrueba);
