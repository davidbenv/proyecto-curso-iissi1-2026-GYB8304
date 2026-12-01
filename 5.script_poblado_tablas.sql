USE cine;

INSERT INTO Usuarios(email, password, nombre, apellido, fechaNacimiento, rol) VALUES
 ('admin@cine.es',      '$2y$10$hashDemoAdmin',    'Laura',  'Gómez Ruiz',   '1985-04-12', 'ADMINISTRADOR'),
 ('mclovin@correo.es',  '$2y$10$hashDemoMcLovin',  'McLovin','Fogell',       '2001-06-03', 'ESPECTADOR'),
 ('johncena@correo.es', '$2y$10$hashDemoJohnCena', 'John',   'Cena',        '1977-04-23', 'ESPECTADOR'),
 ('ana@correo.es',      '$2y$10$hashDemoAna',      'Ana',    'Martín Soto', '1998-11-30', 'ESPECTADOR');

INSERT INTO Artistas(nombre, apellido, nacionalidad) VALUES
 ('Christopher', 'Nolan',    'Reino Unido'),   -- 1
 ('Leonardo',    'DiCaprio', 'Estados Unidos'),-- 2
 ('Tom',         'Hanks',    'Estados Unidos'),-- 3
 ('Joaquin',     'Phoenix',  'Estados Unidos'),-- 4
 ('Jonah',       'Hill',     'Estados Unidos');-- 5

CALL sp_crear_pelicula('Inception',
  'Un ladrón especializado en robar secretos del subconsciente recibe un encargo imposible.',
  148, '+12', 'Ciencia ficción', 1);
CALL sp_crear_pelicula('Toy Story',
  'Los juguetes de Andy cobran vida cuando nadie los ve.',
  81, 'TP', 'Animación', 3);
CALL sp_crear_pelicula('Superbad',
  'Dos amigos intentan conseguir alcohol para una fiesta antes de acabar el instituto.',
  113, '+16', 'Comedia', 5);
CALL sp_crear_pelicula('Joker',
  'Un humorista fracasado se transforma en un criminal en Gotham.',
  122, '+16', 'Drama', 4);


INSERT INTO PeliculasGeneros(peliculaId, genero)
SELECT id, 'Acción' FROM Peliculas WHERE titulo = 'Inception';
INSERT INTO PeliculasGeneros(peliculaId, genero)
SELECT id, 'Comedia' FROM Peliculas WHERE titulo = 'Toy Story';
INSERT INTO Participaciones(peliculaId, artistaId)
SELECT id, 2 FROM Peliculas WHERE titulo = 'Inception';

CALL sp_crear_sala(1, 40, '2D',   4, 10);
CALL sp_crear_sala(2, 30, 'IMAX', 3, 10);

SET @dia = DATE_ADD(CURDATE(), INTERVAL 7 DAY);
SET @p_incep    = (SELECT id FROM Peliculas WHERE titulo = 'Inception');
SET @p_toy      = (SELECT id FROM Peliculas WHERE titulo = 'Toy Story');
SET @p_superbad = (SELECT id FROM Peliculas WHERE titulo = 'Superbad');
SET @p_joker    = (SELECT id FROM Peliculas WHERE titulo = 'Joker');

CALL sp_programar_sesion(@p_incep, 1,
                         TIMESTAMP(@dia, '18:00:00'), 9.50);
CALL sp_programar_sesion(@p_toy, 1,
                         TIMESTAMP(@dia, '21:00:00'), 7.00);
CALL sp_programar_sesion(@p_superbad, 2,
                         TIMESTAMP(@dia, '19:00:00'), 8.00);
CALL sp_programar_sesion(@p_joker, 2,
                         TIMESTAMP(DATE_ADD(@dia, INTERVAL 1 DAY), '20:00:00'), 8.50);
CALL sp_programar_sesion(@p_incep, 2,
                         TIMESTAMP(DATE_ADD(@dia, INTERVAL 1 DAY), '17:00:00'), 11.00);

SET @u_mclovin = (SELECT id FROM Usuarios WHERE email = 'mclovin@correo.es');
SET @u_john    = (SELECT id FROM Usuarios WHERE email = 'johncena@correo.es');
SET @u_ana     = (SELECT id FROM Usuarios WHERE email = 'ana@correo.es');
SET @s_incep   = (SELECT s.id FROM Sesiones s JOIN Peliculas p ON p.id = s.peliculaId
                   WHERE p.titulo = 'Inception' AND s.salaId = 1);
SET @butacas1  = (SELECT GROUP_CONCAT(id) FROM Butacas
                   WHERE salaId = 1 AND fila = 'A' AND numero BETWEEN 1 AND 4);

CALL sp_reservar(@u_mclovin, @s_incep, @butacas1, @cod1);
SET @r1 = (SELECT id FROM Reservas WHERE codigo = @cod1);
CALL sp_pagar_reserva(@r1);

SET @butacas2 = (SELECT GROUP_CONCAT(id) FROM Butacas
                  WHERE salaId = 1 AND fila = 'B' AND numero BETWEEN 5 AND 6);
CALL sp_reservar(@u_ana, @s_incep, @butacas2, @cod2);

SET @s_superbad = (SELECT s.id FROM Sesiones s JOIN Peliculas p ON p.id = s.peliculaId
                    WHERE p.titulo = 'Superbad');
SET @butacas3 = (SELECT GROUP_CONCAT(id) FROM Butacas
                  WHERE salaId = 2 AND fila = 'C' AND numero BETWEEN 1 AND 2);
CALL sp_reservar(@u_john, @s_superbad, @butacas3, @cod3);
SET @r3 = (SELECT id FROM Reservas WHERE codigo = @cod3);
CALL sp_cancelar_reserva(@r3);

CALL sp_valorar(@u_mclovin, @p_incep, 5, 'Increíble, hay que verla dos veces.');
CALL sp_valorar(@u_john,    @p_incep, 4, NULL);
CALL sp_valorar(@u_ana, @p_toy, 5, 'Un clásico.');

-- Comprobación rápida:
-- SELECT fn_nota_media(@p_incep);                -- 4.50
-- SELECT fn_precio_reserva(@r1);                 -- 34.20
-- SELECT fn_butacas_disponibles(@s_incep);       -- 34
