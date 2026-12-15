DROP TABLE IF EXISTS ReservaButacas;
DROP TABLE IF EXISTS Participaciones;
DROP TABLE IF EXISTS PeliculasGeneros;
DROP TABLE IF EXISTS Valoraciones;
DROP TABLE IF EXISTS Reservas;
DROP TABLE IF EXISTS Sesiones;
DROP TABLE IF EXISTS Butacas;
DROP TABLE IF EXISTS Salas;
DROP TABLE IF EXISTS Artistas;
DROP TABLE IF EXISTS Peliculas;
DROP TABLE IF EXISTS Administradores;
DROP TABLE IF EXISTS Espectadores;
DROP TABLE IF EXISTS Usuarios;

-- Entidades

-- RI-001
CREATE TABLE Usuarios (
    id INT PRIMARY KEY AUTO_INCREMENT,
    email VARCHAR(255) UNIQUE NOT NULL,
    contraseña VARCHAR(255) NOT NULL,
    nombre VARCHAR(255) NOT NULL,
    apellido VARCHAR(255) NOT NULL,
    fechaNacimiento DATE NOT NULL
);

-- RI-001
CREATE TABLE Espectadores (
    id INT PRIMARY KEY AUTO_INCREMENT,
    usuarioId INT UNIQUE NOT NULL,
    FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- RI-001
CREATE TABLE Administradores (
    id INT PRIMARY KEY AUTO_INCREMENT,
    usuarioId INT UNIQUE NOT NULL,
    FOREIGN KEY (usuarioId) REFERENCES Usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- RI-002
CREATE TABLE Peliculas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    titulo VARCHAR(255) NOT NULL,
    argumento TEXT NOT NULL,
    duracion INT NOT NULL CHECK (duracion > 0),
    clasificacionEdad VARCHAR(5) NOT NULL CHECK (clasificacionEdad IN ('TP', '+7', '+12', '+16', '+18'))
);

-- RI-003
CREATE TABLE Artistas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nombre VARCHAR(255) NOT NULL,
    apellido VARCHAR(255) NOT NULL,
    nacionalidad VARCHAR(255) NOT NULL
);

-- RI-004
CREATE TABLE Salas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    numero INT UNIQUE NOT NULL,
    capacidad INT NOT NULL CHECK (capacidad > 0),
    tipoPantalla VARCHAR(255) NOT NULL
);

-- RI-005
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

-- RI-006
CREATE TABLE Sesiones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    salaId INT NOT NULL,
    fechaHora DATETIME NOT NULL,
    precio DECIMAL(10, 2) NOT NULL CHECK (precio >= 0),
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    FOREIGN KEY (salaId) REFERENCES Salas(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
);

-- RI-007
CREATE TABLE Reservas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    codigoReserva VARCHAR(20) UNIQUE NOT NULL,
    fechaCompra DATETIME NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE' CHECK (estado IN ('PENDIENTE', 'PAGADA', 'CANCELADA')),
    espectadorId INT NOT NULL,
    sesionId INT NOT NULL,
    FOREIGN KEY (espectadorId) REFERENCES Espectadores(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    FOREIGN KEY (sesionId) REFERENCES Sesiones(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
);

-- RI-008
CREATE TABLE Valoraciones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    puntuacion INT NOT NULL CHECK (puntuacion >= 0 AND puntuacion <= 5),
    comentario TEXT,
    fecha DATETIME NOT NULL,
    espectadorId INT NOT NULL,
    peliculaId INT NOT NULL,
    FOREIGN KEY (espectadorId) REFERENCES Espectadores(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE (espectadorId, peliculaId)
);

-- Atributo multivaluado genero [1..*] de Pelicula

-- RI-002
CREATE TABLE PeliculasGeneros (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    genero VARCHAR(50) NOT NULL CHECK (genero IN ('ACCION', 'COMEDIA', 'DRAMA', 'CIENCIA_FICCION', 'TERROR', 'ANIMACION')),
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE (peliculaId, genero)
);

-- Entidades asociativas

-- RI-003: Asociación participa (Pelicula * - 1..* Artista)
CREATE TABLE Participaciones (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peliculaId INT NOT NULL,
    artistaId INT NOT NULL,
    FOREIGN KEY (peliculaId) REFERENCES Peliculas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (artistaId) REFERENCES Artistas(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    UNIQUE (peliculaId, artistaId)
);

-- RI-007: Asociación incluye (Reserva * - 1..* Butaca)
CREATE TABLE ReservaButacas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    reservaId INT NOT NULL,
    butacaId INT NOT NULL,
    FOREIGN KEY (reservaId) REFERENCES Reservas(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (butacaId) REFERENCES Butacas(id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    UNIQUE (reservaId, butacaId)
);
