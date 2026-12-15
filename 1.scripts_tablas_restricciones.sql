-- Script de creación de tablas y restricciones
-- Proyecto: Gestión de reservas de cine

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

-- RI-001: Usuarios (Espectador y Administrador en la misma tabla, se distinguen por el rol)
CREATE TABLE Usuarios (
    id INT PRIMARY KEY AUTO_INCREMENT,
    email VARCHAR(255) UNIQUE NOT NULL CHECK (email LIKE '%_@_%._%'),
    contraseña VARCHAR(255) NOT NULL,
    nombre VARCHAR(255) NOT NULL,
    apellido VARCHAR(255) NOT NULL,
    fechaNacimiento DATE NOT NULL,
    rol ENUM('ESPECTADOR', 'ADMINISTRADOR') NOT NULL DEFAULT 'ESPECTADOR'
);

-- RI-002: Películas
CREATE TABLE Peliculas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    titulo VARCHAR(255) NOT NULL,
    argumento TEXT NOT NULL,
    duracion INT NOT NULL CHECK (duracion > 0),
    clasificacionEdad ENUM('TP', '+7', '+12', '+16', '+18') NOT NULL
);

-- RI-002: Géneros de cada película (una película tiene uno o varios géneros)
CREATE TABLE PeliculasGeneros (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    genero ENUM('ACCION', 'COMEDIA', 'DRAMA', 'CIENCIA_FICCION', 'TERROR', 'ANIMACION') NOT NULL,
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE (peliculaId, genero)
);

-- RI-003: Artistas
CREATE TABLE Artistas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nombre VARCHAR(255) NOT NULL,
    apellido VARCHAR(255) NOT NULL,
    nacionalidad VARCHAR(255) NOT NULL
);

-- RI-003: Participación de los artistas en las películas
CREATE TABLE Participaciones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    artistaId INT NOT NULL,
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (artistaId) REFERENCES Artistas(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    UNIQUE (peliculaId, artistaId)
);

-- RI-004: Salas
CREATE TABLE Salas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    numero INT UNIQUE NOT NULL,
    capacidad INT NOT NULL CHECK (capacidad > 0),
    tipoPantalla VARCHAR(255) NOT NULL
);

-- RI-005: Butacas (si se borra la sala se borran sus butacas)
CREATE TABLE Butacas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    salaId INT NOT NULL,
    fila INT NOT NULL CHECK (fila > 0),
    numero INT NOT NULL CHECK (numero > 0),
    FOREIGN KEY (salaId) REFERENCES Salas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE (salaId, fila, numero)
);

-- RI-006: Sesiones
-- RN-008: ON DELETE RESTRICT no deja borrar películas ni salas que tengan sesiones
CREATE TABLE Sesiones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    salaId INT NOT NULL,
    fechaHora DATETIME NOT NULL,
    precio DECIMAL(10, 2) NOT NULL CHECK (precio >= 0),
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    FOREIGN KEY (salaId) REFERENCES Salas(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- RI-007: Reservas
CREATE TABLE Reservas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    codigo VARCHAR(20) UNIQUE NOT NULL,
    usuarioId INT NOT NULL,
    sesionId INT NOT NULL,
    fechaCompra DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('PENDIENTE', 'PAGADA', 'CANCELADA') NOT NULL DEFAULT 'PENDIENTE',
    FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    FOREIGN KEY (sesionId) REFERENCES Sesiones(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- RI-007: Butacas incluidas en cada reserva
CREATE TABLE ReservaButacas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    reservaId INT NOT NULL,
    butacaId INT NOT NULL,
    FOREIGN KEY (reservaId) REFERENCES Reservas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (butacaId) REFERENCES Butacas(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    UNIQUE (reservaId, butacaId)
);

-- RI-008: Valoraciones
-- RN-005: la puntuación es un número entero de 0 a 5
CREATE TABLE Valoraciones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    usuarioId INT NOT NULL,
    peliculaId INT NOT NULL,
    puntuacion INT NOT NULL CHECK (puntuacion >= 0 AND puntuacion <= 5),
    comentario TEXT,
    fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE (usuarioId, peliculaId)
);
