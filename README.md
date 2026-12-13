# Gestión reservas de Cine

## Miembros del grupo L7-XXX-X (sustituir)

1. Benítez Villarejo, David
1. Núñez Muñoz, Iker
1. Donaire Minguet, Juan
1. Fung Chirinos, Steven

## 1. Introducción al problema

- La gestión operativa de un cine requiere coordinar en tiempo real la cartelera, la programación de sesiones por sala, el reparto de películas y la venta de entradas. Cuando estos procesos se administran de forma manual, surgen problemas críticos como la sobreventa de asientos o el conflicto de horarios en una misma sala.

- Para solucionar esta problemática, desarrollamos un sistema de administración del cine que ofrece a los espectadores una plataforma web interactiva para consultar la cartelera, seleccionar y reservar sus asientos, realizar pagos y valorar las películas.

## 2. Glosario de términos
Ningún término no trivial.

## 3. Visión general del sistema

### 3.1. Requisitos generales

- **Gestión de Sesiones:**
  - Como **administrador** quiero gestionar las sesiones que cada película va a tener en las distintas salas del cine, **para**
    gestionar la configuración física del cine y evitar conflictos horarios en una misma sala.

- **Gestión del Catálogo:**
  - Como **administrador**, **quiero** poder gestionar el catálogo de películas **para** poder ofrecer la mayor variedad de películas y estrenos.

- **Gestión de Entradas:**
  - Como **usuario**, **quiero** poder comprar entradas **para** tener acceso a un o unos asientos determinados para una determinada sesión a un determinado precio.

- **Gestión de Salas:**
  - Como **administrador**, **quiero** poder gestionar las salas que disponga el cine **para** poder saber qué salas disponemos y qué aforo tienen.

- **Gestión de Valoraciones:**
  - Como **usuario**, **quiero** poder dejar un comentario y valorar una película que haya visto en el cine **para** que la gente pueda tenerlo en cuenta a la hora de elegir una película.

### 3.2. Usuarios del sistema

| Perfil / Actor | Descripción | 
| :--- | :--- |
| **Cliente Registrado**<br>*(Espectador)* | Espectador que tiene un usuario en la plataforma. |
| **Gestor del Cine**<br>*(Administrador)* | Personal interno autorizado responsable de la gestión del cine. |

## 4. Catálogo de requisitos

### 4.1. Requisitos funcionales

#### RF-01 Consultar cartelera
- **Como:** Espectador
- **Quiero:** Ver las sesiones futuras de una película con su fecha, sala, precio y número de butacas disponibles, y la fila y número de las butacas libres de cada una.
- **Para:** Elegir cuándo ir y dónde sentarme.

#### RF-02 Añadir sesiones a la cartelera
- **Como:** Administrador
- **Quiero:** Poder añadir sesiones de distintas películas, a distintas horas y en distintas salas a la cartelera.
- **Para:** Que los espectadores puedan reservar su butaca en cualquiera de las sesiones disponibles.

#### RF-03 Eliminar sesiones
- **Como:** Administrador
- **Quiero:** Poder eliminar sesiones que estaban en cartelera (siempre que no tengan reservas pendientes o pagadas).
- **Para:** Cancelar sesiones que no se vayan a proyectar en el cine.

#### RF-04 Modificar sesiones de la cartelera
- **Como:** Administrador
- **Quiero:** Poder modificar la película, sala, fecha/hora o precio de una sesión existente (siempre que no tenga reservas pendientes o pagadas).
- **Para:** Mantener actualizada la programación de la cartelera.

#### RF-05 Reservar butacas
- **Como:** Espectador
- **Quiero:** Seleccionar una o varias butacas libres de una sesión futura y reservarlas, obteniendo un código de reserva único y el precio total.
- **Para:** Asegurar mi asiento.

#### RF-06 Cancelar reserva
- **Como:** Espectador
- **Quiero:** Cancelar una reserva Pendiente o Pagada (respetando la antelación mínima de 2 horas).
- **Para:** Liberar las butacas y anular la compra.

#### RF-07 Pagar reserva
- **Como:** Espectador
- **Quiero:** Pagar una reserva Pendiente.
- **Para:** Confirmar mis entradas.

#### RF-08 Valorar película
- **Como:** Espectador
- **Quiero:** Puntuar con un entero de 0 a 5 y comentar una película (una única vez por película).
- **Para:** Compartir mi opinión y que se actualice su nota media.

#### RF-09 Consultar historial de reservas
- **Como:** Espectador
- **Quiero:** Consultar mis reservas con su código, película, fecha, estado, número de butacas y precio total.
- **Para:** Llevar el control de mis compras.

#### RF-10 Añadir película al catálogo
- **Como:** Administrador
- **Quiero:** Dar de alta una película junto con al menos un género y una participación de artista.
- **Para:** Ampliar el catálogo de películas disponibles para programar sesiones.

#### RF-11 Crear sala con sus butacas
- **Como:** Administrador
- **Quiero:** Dar de alta una sala indicando su número, capacidad, tipo de pantalla y distribución de filas y butacas.
- **Para:** Disponer de salas configuradas donde programar proyecciones.

### 4.1.1. Requisitos de información

#### RI-001 Información sobre los usuarios

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a los usuarios: email (único), contraseña, nombre, apellido y fecha de nacimiento, todos obligatorios. Cada usuario es espectador o administrador
- **Para:** Identificar a los usuarios y gestionar su acceso

#### RI-002 Información sobre las películas

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las películas: título, argumento, duración (en minutos, mayor que 0), clasificación por edad y géneros. Cada película tiene al menos un género, tomado de una lista cerrada: Acción, Comedia, Drama, Ciencia ficción, Terror, Animación. La nota media no se almacena: se calcula como la media de las puntuaciones recibidas, o nula si no hay ninguna
- **Para:** Publicar las películas en la cartelera

#### RI-003 Información sobre los artistas

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a los artistas: nombre, apellido y nacionalidad. Cada película tiene al menos una participación de un artista, y un artista puede participar en varias películas
- **Para:** Conocer la participación de los artistas en las películas

#### RI-004 Información sobre las salas

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las salas: número (único), capacidad (mayor que 0) y tipo de pantalla. Cada sala contiene al menos una butaca
- **Para:** Programar sesiones en ellas

#### RI-005 Información sobre las butacas

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las butacas de cada sala: fila y número. Cada butaca pertenece a una única sala y no se repite la pareja de fila y número dentro de ella
- **Para:** Poder reservarlas

#### RI-006 Información sobre las sesiones

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las sesiones: fecha y hora, y precio (mayor o igual que 0). Cada sesión corresponde a una película y a una sala. Las butacas disponibles no se almacenan: se derivan de las reservas no canceladas
- **Para:** Ofrecer proyecciones concretas a los espectadores

#### RI-007 Información sobre las reservas

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las reservas: código de reserva (único), fecha de compra y estado (Pendiente, Pagada o Cancelada). El precio no se almacena: se calcula a partir del precio de la sesión y el descuento de la regla RN-004 si corresponde. Cada reserva pertenece a un espectador, corresponde a una sesión e incluye una o más butacas
- **Para:** Controlar la ocupación y las ventas

#### RI-008 Información sobre las valoraciones

- **Como:** Administrador del cine
- **Quiero:** Disponer de la información correspondiente a las valoraciones: puntuación (entero de 0 a 5), comentario (opcional) y fecha. Cada valoración pertenece a un espectador y a una película, y no puede haber dos del mismo espectador para la misma película
- **Para:** Calcular la nota media de cada película

### 4.1.2. Reglas de negocio

#### RN-001 No solapamiento de sesiones en una sala

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: en una sala no puede haber dos sesiones al mismo tiempo. El intervalo ocupado por una sesión es su hora de inicio más la duración de la película más el tiempo de limpieza (15 minutos)
- **Para:** Evitar conflictos de horarios y garantizar la limpieza de la sala

#### RN-002 Máximo de sesiones diarias por película

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: una película no puede tener más de 4 sesiones en el mismo día (según la fecha de inicio de la sesión)
- **Para:** Repartir la programación entre las películas de la cartelera

#### RN-003 Antelación mínima de cancelación

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: una reserva solo puede cancelarse con una antelación mínima de 2 horas respecto al inicio de la sesión
- **Para:** Poder volver a vender las butacas liberadas

#### RN-004 Descuento por reserva de grupo

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: si una reserva incluye 4 o más butacas, se aplica automáticamente un descuento del 10 % sobre el precio total
- **Para:** Fomentar la asistencia en grupo

#### RN-005 Notas de valoración

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: las valoraciones deben ser números enteros de 0 a 5
- **Para:** Obtener una nota media homogénea y comparable entre películas

#### RN-006 Aforo de la sala

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: una sala no puede tener más butacas que su capacidad
- **Para:** Mantener el control estricto del aforo

### 4.2. Mapa de historias de usuario (opcional)
| 1. Exploración y Ficha | 2. Reserva y Compras | 3. Feedback | 4. Administración |
| :--- | :--- | :--- | :--- |
| • **[RI01]** Consultar cartelera y sesiones<br><br>• **[RI02]** Consultar detalle reparto y película | • **[RF01]** Reservar y comprar entradas<br><br>• **[RI03]** Consultar historial de reservas<br><br>• **[RF03]** Solicitar cancelación | • **[RF04]** Registrar valoración | • **[RF02]** Programar sesiones en salas |

### 4.3. Requisitos no funcionales (opcional)

#### RNF 01. Tiempo de respuesta del mapa de la sala
**Historia de usuario:** Como cliente del cine quiero que el plano visual interactivo de la sala cargue en menos de 2 segundos para poder seleccionar mis butacas de forma fluida y sin interrupciones.

#### RNF 02. Cifrado y seguridad en las transacciones
**Historia de usuario:** Como cliente registrado quiero que mis credenciales de acceso y mis datos de pago se procesen mediante protocolos de comunicación segura (HTTPS/TLS) y algoritmos de cifrado para garantizar la confidencialidad y la protección de mi información personal y bancaria.

#### RNF 03. Alta disponibilidad de la plataforma
**Historia de usuario:** Como cliente del cine quiero que la plataforma web presente una disponibilidad del 99.9% del tiempo para poder adquirir entradas a cualquier hora del día, especialmente durante días de gran afluencia o preventa de estrenos.

#### RNF 04. Diseños adaptativos (Responsive Design)
**Historia de usuario:** Como usuario móvil quiero disponer de una interfaz gráfica que se adapte automáticamente al tamaño de pantalla de cualquier dispositivo (Smartphone, Tablet o PC) para navegar y comprar entradas de forma intuitiva independientemente del equipo utilizado.

#### RNF 05. Escalabilidad ante picos de demanda
**Historia de usuario:** Como gestor del cine quiero que la infraestructura de software sea capaz de soportar hasta 1.000 usuarios concurrentes de forma simultánea para prevenir caídas o degradaciones del servicio durante el lanzamiento de películas muy esperadas.

## 5. Modelo conceptual

### 5.1. Diagramas de clases UML

<img width="100%" alt="Modelado_conceptual_proyecto drawio" src="https://github.com/user-attachments/assets/5c12bf50-b7bf-4f7d-bea6-d13e1283b02e" />


### 5.2. Escenarios de prueba

#### Escenario 1: Reserva de grupo con descuento e integración de aforo

El espectador "McLovin" realiza una reserva de 4 butacas para la sesión de las 18:00 h de la película "Inception" en la Sala 1. El sistema calcula el importe aplicando un 10% de descuento (R.N.004) y descuenta 4 asientos del total de butacas disponibles de la sesión.

<img width="100%" alt="Escenario1 drawio" src="https://github.com/user-attachments/assets/dc168e96-72fb-4b41-9ea6-650935dfcee6" />



#### Escenario 2: Valoración de película y recálculo de nota media

Dos espectadores ("McLovin" y "John Cena") emiten sus respectivas opiniones sobre la película "Inception". El sistema registra ambas valoraciones e invoca la propiedad derivada `Pelicula./notaMedia`, obteniendo un promedio de 4.5.


<img width="100%" alt="Escenario2 drawio" src="https://github.com/user-attachments/assets/3b31a431-33fb-42d5-8125-66247775b5d6" />


- con descripción textual y diagrama de objetos UML.

## 6. Matrices de trazabilidad

- Matriz de trazabilidad entre los elementos del modelo conceptual y los requisitos.

|       | Usuario    | Pelicula   | Artista    | Sala/Butaca| Sesión     | Reserva    | Valoración | 
|:------|:-----------|:-----------|:-----------|:-----------|:-----------|:-----------|:-----------|
| RI-1  | X          |            |            |            |            |            |            |
| RI-2  |            | X          |            |            |            |            |            |
| RI-3  |            | X          | X          |            |            |            |            |
| RI-4  |            |            |            | X          |            |            |            |
| RI-5  |            |            |            | X          |            |            |            |
| RI-6  |            | X          |            | X          | X          |            |            |
| RI-7  | X          |            |            | X          | X          | X          |            |
| RI-8  | X          | X          |            |            |            |            | X          |
| RF.1  | X          | X          |            | X          | X          | X          |            |
| RF-2  | X          |            |            | X          | X          | X          |            |
| RF-3  | X          |            |            |            | X          | X          |            |
| RF-4  | X          |            |            |            |            | X          |            |
| RF-5  | X          | X          |            |            |            |            | X          |
| RF-6  | X          | X          |            | X          | X          | X          |            |
| RN-1  |            | X          |            | X          | X          |            |            |
| RN-2  |            | X          |            |            | X          |            |            |
| RN-3  |            |            |            |            | X          | X          |            |
| RN-4  |            |            |            |            | X          | X          |            |
| RN-5  |            |            |            |            |            |            | X          |


-- fin entregable 2 --

## 7. Modelo relacional en 3FN

| Relación | Atributos | Restricciones |
| :--- | :--- | :--- |
| **Usuarios** | **id**, email, password, nombre, apellido, fechaNacimiento, rol | email único; rol ∈ {ESPECTADOR, ADMINISTRADOR} |
| **Peliculas** | **id**, titulo, argumento, duracion, clasificacionEdad | duracion > 0; clasificacionEdad ∈ {TP, +7, +12, +16, +18} |
| **PeliculasGeneros** | **peliculaId**, **genero** | *peliculaId* → Peliculas; genero ∈ lista cerrada de 6 |
| **Artistas** | **id**, nombre, apellido, nacionalidad | |
| **Participaciones** | **peliculaId**, **artistaId** | *peliculaId* → Peliculas; *artistaId* → Artistas |
| **Salas** | **id**, numero, capacidad, tipoPantalla | numero único; capacidad > 0 |
| **Butacas** | **id**, *salaId*, fila, numero | *salaId* → Salas; (salaId, fila, numero) único |
| **Sesiones** | **id**, *peliculaId*, *salaId*, fechaHora, precio | precio ≥ 0; FK a Peliculas y Salas |
| **Reservas** | **id**, codigo, *usuarioId*, *sesionId*, fechaCompra, estado | codigo único; estado ∈ {Pendiente, Pagada, Cancelada} |
| **ReservaButacas** | **reservaId**, **butacaId** | *reservaId* → Reservas; *butacaId* → Butacas |
| **Valoraciones** | **id**, *usuarioId*, *peliculaId*, puntuacion, comentario, fecha | puntuacion entre 0 y 5; (usuarioId, peliculaId) único |

### 7.1.  Justificación de la estrategia de transformación de jerarquías

El modelo conceptual contiene la jerarquía **Usuario → Espectador | Administrador** (disjunta y total, RI-001). Se ha transformado en **una única relación `Usuarios` con un atributo discriminador `rol`** (estrategia de «tabla única»), porque:

- Las subclases **no tienen atributos propios**; dos tablas adicionales solo contendrían la clave.
- Aunque en el modelo conceptual las asociaciones (hace y escribe) parten de la subclase Espectador, al aplicar la estrategia de tabla única toda la jerarquía se consolida en Usuarios, por lo que Reservas.usuarioId y Valoraciones.usuarioId pueden referenciar directamente a Usuarios(id) mediante claves foráneas simples sin necesidad de joins adicionales.
- La disjunción y la totalidad se garantizan con el dominio de `rol` (`ENUM`, `NOT NULL`).
- Que **solo los espectadores** reserven y valoren se verifica con los triggers `trg_reservas_bi` y `trg_valoraciones_bi`.

### 8. Matriz de trazabilidad MC/SQL (opcional):

- Restricciones sobre el MC / Elementos del modelo tecnológico (SQL) (Triggers, checks, etc.)
- Incluir Reglas de negocio — Constraints/Triggers en las matrices de trazabilidad para el entregable 3

| | Usuario | Película | Artista | Sala | Butaca | Sesión | Reserva | Valoración | RN-001 | RN-002 | RN-003 | RN-004 | RN-005 | RN-006 |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| **TABLA-01 Usuarios** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-02 Peliculas** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-03 PeliculasGeneros** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-04 Artistas** |  |  | X |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-05 Participaciones** |  | X | X |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-06 Salas** |  |  |  | X |  |  |  |  |  |  |  |  |  |  |
| **TABLA-07 Butacas** |  |  |  | X | X |  |  |  |  |  |  |  |  |  |
| **TABLA-08 Sesiones** |  | X |  | X |  | X |  |  |  |  |  |  |  |  |
| **TABLA-09 Reservas** | X |  |  |  |  | X | X |  |  |  |  |  |  |  |
| **TABLA-10 ReservaButacas** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |
| **TABLA-11 Valoraciones** | X | X |  |  |  |  |  | X |  |  |  |  |  |  |
| **CONST-01 UNIQUE Usuarios.email + CHECK formato email** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-02 CHECK Peliculas.duracion > 0; ENUM clasificación y géneros** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-03 UNIQUE Salas.numero; CHECK Salas.capacidad > 0** |  |  |  | X |  |  |  |  |  |  |  |  |  |  |
| **CONST-04 UNIQUE Butacas(salaId, fila, numero)** |  |  |  | X | X |  |  |  |  |  |  |  |  |  |
| **CONST-05 CHECK Sesiones.precio >= 0** |  |  |  |  |  | X |  |  |  |  |  |  |  |  |
| **CONST-06 UNIQUE Reservas.codigo; ENUM estado** |  |  |  |  |  |  | X |  |  |  |  |  |  |  |
| **CONST-07 PK compuesta ReservaButacas** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |
| **CONST-08 CHECK Valoraciones.puntuacion BETWEEN 0 AND 5** |  |  |  |  |  |  |  | X |  |  |  |  | X |  |
| **CONST-09 UNIQUE Valoraciones(usuarioId, peliculaId)** | X | X |  |  |  |  |  | X |  |  |  |  |  |  |
| **TRIG-01 trg_usuarios_bi / bu (fecha de nacimiento no futura)** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TRIG-02 trg_butacas_bi / trg_salas_bu (aforo)** |  |  |  | X | X |  |  |  |  |  |  |  |  | X |
| **TRIG-03 trg_sesiones_bi / bu → sp_validar_sesion** |  | X |  | X |  | X |  |  | X | X |  |  |  |  |
| **TRIG-04 trg_sesiones_bu / bd (sesiones con reservas activas)** |  |  |  |  |  | X | X |  |  |  |  |  |  |  |
| **TRIG-05 trg_reservas_bi (espectador, sesión futura, estado inicial)** | X |  |  |  |  | X | X |  |  |  |  |  |  |  |
| **TRIG-06 trg_reservas_bu (transiciones de estado y antelación)** |  |  |  |  |  | X | X |  |  |  | X |  |  |  |
| **TRIG-07 trg_reservabutacas_bi (butaca de la sala y no ocupada)** |  |  |  | X | X | X | X |  |  |  |  |  |  |  |
| **TRIG-08 trg_reservabutacas_bu / bd (butacas inmutables)** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |
| **TRIG-09 trg_valoraciones_bi (solo espectadores)** | X |  |  |  |  |  |  | X |  |  |  |  |  |  |
| **FN-01 fn_precio_reserva (descuento de grupo)** |  |  |  |  | X | X | X |  |  |  |  | X |  |  |

-- fin entregable 3 --

## Referencias


