CREATE DATABASE IF NOT EXISTS cine
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE cine;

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

CREATE TABLE Usuarios (
  id               INT UNSIGNED NOT NULL AUTO_INCREMENT,
  email            VARCHAR(100) NOT NULL,
  password         VARCHAR(255) NOT NULL,   -- se guarda el hash, nunca la contraseña
  nombre           VARCHAR(50)  NOT NULL,
  apellido         VARCHAR(80)  NOT NULL,
  fechaNacimiento  DATE         NOT NULL,
  rol              ENUM('ESPECTADOR','ADMINISTRADOR') NOT NULL DEFAULT 'ESPECTADOR',
  CONSTRAINT pk_usuarios PRIMARY KEY (id),
  CONSTRAINT uq_usuarios_email UNIQUE (email),
  CONSTRAINT ck_usuarios_email CHECK (email REGEXP '^[^@ ]+@[^@ ]+\\.[^@ ]+$')
) ENGINE = InnoDB;

CREATE TABLE Peliculas (
  id                INT UNSIGNED NOT NULL AUTO_INCREMENT,
  titulo            VARCHAR(150) NOT NULL,
  argumento         TEXT         NOT NULL,
  duracion          SMALLINT UNSIGNED NOT NULL,          -- minutos
  clasificacionEdad ENUM('TP','+7','+12','+16','+18') NOT NULL,
  CONSTRAINT pk_peliculas PRIMARY KEY (id),
  CONSTRAINT ck_peliculas_duracion CHECK (duracion > 0)
) ENGINE = InnoDB;

CREATE TABLE PeliculasGeneros (
  peliculaId INT UNSIGNED NOT NULL,
  genero     ENUM('Acción','Comedia','Drama','Ciencia ficción','Terror','Animación') NOT NULL,
  CONSTRAINT pk_peliculasgeneros PRIMARY KEY (peliculaId, genero),
  CONSTRAINT fk_pg_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Artistas (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre       VARCHAR(50) NOT NULL,
  apellido     VARCHAR(80) NOT NULL,
  nacionalidad VARCHAR(50) NOT NULL,
  CONSTRAINT pk_artistas PRIMARY KEY (id)
) ENGINE = InnoDB;

CREATE TABLE Participaciones (
  peliculaId INT UNSIGNED NOT NULL,
  artistaId  INT UNSIGNED NOT NULL,
  CONSTRAINT pk_participaciones PRIMARY KEY (peliculaId, artistaId),
  CONSTRAINT fk_part_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_part_artista FOREIGN KEY (artistaId) REFERENCES Artistas(id)
    ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Salas (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  numero       SMALLINT UNSIGNED NOT NULL,
  capacidad    SMALLINT UNSIGNED NOT NULL,
  tipoPantalla VARCHAR(30) NOT NULL,                      -- 2D, 3D, IMAX...
  CONSTRAINT pk_salas PRIMARY KEY (id),
  CONSTRAINT uq_salas_numero UNIQUE (numero),
  CONSTRAINT ck_salas_capacidad CHECK (capacidad > 0)
) ENGINE = InnoDB;

CREATE TABLE Butacas (
  id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  salaId  INT UNSIGNED NOT NULL,
  fila    VARCHAR(2)   NOT NULL,
  numero  SMALLINT UNSIGNED NOT NULL,
  CONSTRAINT pk_butacas PRIMARY KEY (id),
  CONSTRAINT uq_butacas_posicion UNIQUE (salaId, fila, numero),
  CONSTRAINT ck_butacas_numero CHECK (numero > 0),
  CONSTRAINT fk_butacas_sala FOREIGN KEY (salaId) REFERENCES Salas(id)
    ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Sesiones (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  peliculaId INT UNSIGNED NOT NULL,
  salaId     INT UNSIGNED NOT NULL,
  fechaHora  DATETIME     NOT NULL,
  precio     DECIMAL(6,2) NOT NULL,
  CONSTRAINT pk_sesiones PRIMARY KEY (id),
  CONSTRAINT ck_sesiones_precio CHECK (precio >= 0),
  CONSTRAINT fk_sesiones_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE RESTRICT,
  CONSTRAINT fk_sesiones_sala FOREIGN KEY (salaId) REFERENCES Salas(id)
    ON DELETE RESTRICT,
  INDEX idx_sesiones_sala_fecha (salaId, fechaHora),
  INDEX idx_sesiones_pelicula_fecha (peliculaId, fechaHora)
) ENGINE = InnoDB;

CREATE TABLE Reservas (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  codigo      VARCHAR(20)  NOT NULL,
  usuarioId   INT UNSIGNED NOT NULL,
  sesionId    INT UNSIGNED NOT NULL,
  fechaCompra DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado      ENUM('Pendiente','Pagada','Cancelada') NOT NULL DEFAULT 'Pendiente',
  CONSTRAINT pk_reservas PRIMARY KEY (id),
  CONSTRAINT uq_reservas_codigo UNIQUE (codigo),
  CONSTRAINT fk_reservas_usuario FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
    ON DELETE RESTRICT,
  CONSTRAINT fk_reservas_sesion FOREIGN KEY (sesionId) REFERENCES Sesiones(id)
    ON DELETE RESTRICT,
  INDEX idx_reservas_sesion_estado (sesionId, estado)
) ENGINE = InnoDB;

CREATE TABLE ReservaButacas (
  reservaId INT UNSIGNED NOT NULL,
  butacaId  INT UNSIGNED NOT NULL,
  CONSTRAINT pk_reservabutacas PRIMARY KEY (reservaId, butacaId),
  CONSTRAINT fk_rb_reserva FOREIGN KEY (reservaId) REFERENCES Reservas(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_rb_butaca FOREIGN KEY (butacaId) REFERENCES Butacas(id)
    ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Valoraciones (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  usuarioId   INT UNSIGNED NOT NULL,
  peliculaId  INT UNSIGNED NOT NULL,
  puntuacion  TINYINT UNSIGNED NOT NULL,
  comentario  TEXT NULL,
  fecha       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_valoraciones PRIMARY KEY (id),
  CONSTRAINT uq_valoraciones_usuario_pelicula UNIQUE (usuarioId, peliculaId),
  CONSTRAINT ck_valoraciones_puntuacion CHECK (puntuacion BETWEEN 0 AND 5),
  CONSTRAINT fk_val_usuario FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_val_pelicula FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
    ON DELETE CASCADE
) ENGINE = InnoDB;
