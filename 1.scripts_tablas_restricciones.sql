-- =============================================================
-- 1. SCRIPT DE CREACIÓN DE TABLAS Y RESTRICCIONES
-- Proyecto: Gestión de reservas de cine
-- =============================================================

CREATE DATABASE IF NOT EXISTS cine
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE cine;

-- Borramos las tablas en orden inverso para no tener problemas con las FK
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS ReservaButacas;
DROP TABLE IF EXISTS Valoraciones;
DROP TABLE IF EXISTS Reservas;
DROP TABLE IF EXISTS Sesiones;
DROP TABLE IF EXISTS Butacas;
DROP TABLE IF EXISTS Salas;
DROP TABLE IF EXISTS Participaciones;
DROP TABLE IF EXISTS Artistas;
DROP TABLE IF EXISTS PeliculasGeneros;
DROP TABLE IF EXISTS Peliculas;
DROP TABLE IF EXISTS Usuarios;
SET FOREIGN_KEY_CHECKS = 1;


-- RI-001: Usuarios (jerarquía Espectador | Administrador en una sola tabla con rol)
CREATE TABLE Usuarios (
  id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  email           VARCHAR(100) NOT NULL,
  password        VARCHAR(255) NOT NULL,
  nombre          VARCHAR(50)  NOT NULL,
  apellido        VARCHAR(80)  NOT NULL,
  fechaNacimiento DATE         NOT NULL,
  rol             ENUM('ESPECTADOR', 'ADMINISTRADOR') NOT NULL DEFAULT 'ESPECTADOR',
  PRIMARY KEY (id),
  CONSTRAINT uq_usuarios_email UNIQUE (email),
  CONSTRAINT ck_usuarios_email CHECK (email LIKE '%_@_%._%')
);

-- RI-002: Películas
CREATE TABLE Peliculas (
  id                INT UNSIGNED NOT NULL AUTO_INCREMENT,
  titulo            VARCHAR(150) NOT NULL,
  argumento         TEXT         NOT NULL,
  duracion          SMALLINT UNSIGNED NOT NULL,   -- en minutos
  clasificacionEdad ENUM('TP', '+7', '+12', '+16', '+18') NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT ck_peliculas_duracion CHECK (duracion > 0)
);

-- RI-002: géneros de cada película (atributo multivaluado genero [1..*])
CREATE TABLE PeliculasGeneros (
  peliculaId INT UNSIGNED NOT NULL,
  genero     ENUM('Acción', 'Comedia', 'Drama', 'Ciencia ficción', 'Terror', 'Animación') NOT NULL,
  PRIMARY KEY (peliculaId, genero),
  CONSTRAINT fk_generos_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE
);

-- RI-003: Artistas
CREATE TABLE Artistas (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre       VARCHAR(50) NOT NULL,
  apellido     VARCHAR(80) NOT NULL,
  nacionalidad VARCHAR(50) NOT NULL,
  PRIMARY KEY (id)
);

-- RI-003: asociación participa (Pelicula * - 1..* Artista)
CREATE TABLE Participaciones (
  peliculaId INT UNSIGNED NOT NULL,
  artistaId  INT UNSIGNED NOT NULL,
  PRIMARY KEY (peliculaId, artistaId),
  CONSTRAINT fk_participaciones_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_participaciones_artista FOREIGN KEY (artistaId) REFERENCES Artistas(id)
    ON DELETE RESTRICT
);

-- RI-004: Salas
CREATE TABLE Salas (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  numero       SMALLINT UNSIGNED NOT NULL,
  capacidad    SMALLINT UNSIGNED NOT NULL,
  tipoPantalla VARCHAR(30) NOT NULL,   -- 2D, 3D, IMAX...
  PRIMARY KEY (id),
  CONSTRAINT uq_salas_numero UNIQUE (numero),
  CONSTRAINT ck_salas_capacidad CHECK (capacidad > 0)
);

-- RI-005: Butacas (composición Sala-Butaca: si se borra la sala se borran sus butacas)
CREATE TABLE Butacas (
  id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  salaId INT UNSIGNED NOT NULL,
  fila   TINYINT UNSIGNED NOT NULL,
  numero TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT uq_butacas_posicion UNIQUE (salaId, fila, numero),
  CONSTRAINT ck_butacas_fila CHECK (fila > 0),
  CONSTRAINT ck_butacas_numero CHECK (numero > 0),
  CONSTRAINT fk_butacas_sala FOREIGN KEY (salaId) REFERENCES Salas(id)
    ON DELETE CASCADE
);

-- RI-006: Sesiones
-- RN-008: ON DELETE RESTRICT impide borrar películas o salas con sesiones
CREATE TABLE Sesiones (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  peliculaId INT UNSIGNED NOT NULL,
  salaId     INT UNSIGNED NOT NULL,
  fechaHora  DATETIME     NOT NULL,
  precio     DECIMAL(6,2) NOT NULL,
  PRIMARY KEY (id),
  CONSTRAINT ck_sesiones_precio CHECK (precio >= 0),
  CONSTRAINT fk_sesiones_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE RESTRICT,
  CONSTRAINT fk_sesiones_sala FOREIGN KEY (salaId) REFERENCES Salas(id)
    ON DELETE RESTRICT
);

-- RI-007: Reservas
CREATE TABLE Reservas (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo      VARCHAR(20)  NOT NULL,
  usuarioId   INT UNSIGNED NOT NULL,
  sesionId    INT UNSIGNED NOT NULL,
  fechaCompra DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado      ENUM('Pendiente', 'Pagada', 'Cancelada') NOT NULL DEFAULT 'Pendiente',
  PRIMARY KEY (id),
  CONSTRAINT uq_reservas_codigo UNIQUE (codigo),
  CONSTRAINT fk_reservas_usuario FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
    ON DELETE RESTRICT,
  CONSTRAINT fk_reservas_sesion FOREIGN KEY (sesionId) REFERENCES Sesiones(id)
    ON DELETE RESTRICT
);

-- RI-007: asociación incluye (Reserva * - 1..* Butaca)
CREATE TABLE ReservaButacas (
  reservaId INT UNSIGNED NOT NULL,
  butacaId  INT UNSIGNED NOT NULL,
  PRIMARY KEY (reservaId, butacaId),
  CONSTRAINT fk_reservabutacas_reserva FOREIGN KEY (reservaId) REFERENCES Reservas(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_reservabutacas_butaca FOREIGN KEY (butacaId) REFERENCES Butacas(id)
    ON DELETE RESTRICT
);

-- RI-008: Valoraciones
-- RN-005: la puntuación es un entero entre 0 y 5
CREATE TABLE Valoraciones (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  usuarioId  INT UNSIGNED NOT NULL,
  peliculaId INT UNSIGNED NOT NULL,
  puntuacion TINYINT UNSIGNED NOT NULL,
  comentario TEXT NULL,
  fecha      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  CONSTRAINT uq_valoraciones_usuario_pelicula UNIQUE (usuarioId, peliculaId),
  CONSTRAINT ck_valoraciones_puntuacion CHECK (puntuacion BETWEEN 0 AND 5),
  CONSTRAINT fk_valoraciones_usuario FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_valoraciones_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE
);
