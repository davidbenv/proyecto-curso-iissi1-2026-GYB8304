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

- **Aforo:** número máximo de butacas que puede tener una sala; coincide con su capacidad.
- **Cartelera:** conjunto de sesiones programadas que los espectadores pueden consultar y reservar.
- **Clasificación por edad:** calificación que indica la edad mínima recomendada para ver una película (TP, +7, +12, +16, +18).
- **Descuento de grupo:** reducción del 10 % sobre el precio total que se aplica a las reservas de 4 o más butacas.
- **Nota media:** media aritmética de las puntuaciones que los espectadores han dado a una película.
- **Sesión:** proyección de una película en una sala concreta, en una fecha y hora determinadas y con un precio por butaca.
- **Tiempo de limpieza:** intervalo de 15 minutos tras cada sesión durante el cual la sala no puede usarse para otra proyección.
- **Tipo de pantalla:** tecnología de proyección de una sala (por ejemplo, 2D, 3D o IMAX).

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

#### RF-04 Consultar catálogo de películas
- **Como:** Espectador
- **Quiero:** Ver las películas del catálogo con su título, argumento, duración, clasificación por edad, géneros, artistas que participan y nota media.
- **Para:** Decidir qué película quiero ver.

#### RF-05 Añadir películas al catálogo
- **Como:** Administrador
- **Quiero:** Poder añadir películas al catálogo indicando al menos un género y una participación de artista.
- **Para:** Ofrecer la mayor variedad de películas y estrenos sobre los que programar sesiones.

#### RF-06 Eliminar películas del catálogo
- **Como:** Administrador
- **Quiero:** Poder eliminar películas del catálogo (siempre que no tengan sesiones programadas).
- **Para:** Retirar las películas que ya no se vayan a proyectar en el cine.

#### RF-07 Consultar mis reservas
- **Como:** Espectador
- **Quiero:** Ver mis reservas con su código, película, fecha y hora de la sesión, estado, butacas reservadas y precio total.
- **Para:** Llevar el control de mis entradas.

#### RF-08 Reservar butacas
- **Como:** Espectador
- **Quiero:** Poder seleccionar una o varias butacas libres de una sesión futura y reservarlas, obteniendo un código de reserva único y el precio total (con el descuento de grupo si corresponde), para pagarla posteriormente.
- **Para:** Asegurar mi asiento en la sesión elegida.

#### RF-09 Cancelar reservas
- **Como:** Espectador
- **Quiero:** Poder cancelar una reserva Pendiente o Pagada (siempre que falten al menos 2 horas para el inicio de la sesión).
- **Para:** Liberar las butacas y anular la compra.

#### RF-10 Consultar salas
- **Como:** Administrador
- **Quiero:** Ver las salas del cine con su número, capacidad, tipo de pantalla y la fila y número de sus butacas.
- **Para:** Saber qué salas dispone el cine y qué aforo tienen.

#### RF-11 Añadir salas
- **Como:** Administrador
- **Quiero:** Poder añadir salas indicando su número, capacidad, tipo de pantalla y sus butacas (sin superar la capacidad de la sala).
- **Para:** Disponer de salas configuradas donde programar sesiones.

#### RF-12 Eliminar salas
- **Como:** Administrador
- **Quiero:** Poder eliminar salas del cine (siempre que no tengan sesiones programadas).
- **Para:** Mantener actualizada la configuración física del cine.

#### RF-13 Consultar valoraciones de una película
- **Como:** Espectador
- **Quiero:** Ver las valoraciones de una película con su puntuación, comentario y fecha, junto con su nota media.
- **Para:** Tener en cuenta la opinión de otros espectadores a la hora de elegir una película.

#### RF-14 Añadir valoraciones
- **Como:** Espectador
- **Quiero:** Poder valorar una película con un entero de 0 a 5 y un comentario opcional (una única vez por película).
- **Para:** Compartir mi opinión y que se actualice su nota media.

#### RF-15 Eliminar valoraciones
- **Como:** Espectador
- **Quiero:** Poder eliminar una valoración que haya escrito.
- **Para:** Retirar mi opinión y que se recalcule la nota media de la película.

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

#### RN-007 Eliminación de sesiones con reservas activas

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: una sesión que tenga reservas Pendientes o Pagadas no puede eliminarse de la cartelera
- **Para:** No dejar sin proyección a los espectadores que ya han reservado sus butacas

#### RN-008 Eliminación de películas y salas con sesiones programadas

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: no puede eliminarse una película del catálogo ni una sala del cine mientras tenga sesiones programadas
- **Para:** Mantener la coherencia entre el catálogo, las salas y la cartelera

#### RN-009 Reserva de butacas libres en sesiones futuras

- **Como:** Administrador del cine
- **Quiero:** Que se cumpla la siguiente regla de negocio: solo pueden reservarse butacas de sesiones que aún no hayan comenzado; cada butaca reservada debe pertenecer a la sala de la sesión y no puede estar incluida en otra reserva no cancelada de la misma sesión
- **Para:** Evitar la sobreventa de asientos

### 4.1.3. Pruebas de aceptación de reglas de negocio

| Prueba | Regla | Situación de partida | Acción | Resultado esperado |
| :--- | :--- | :--- | :--- | :--- |
| PA-01 | RN-001 | La Sala 1 tiene una sesión de "Inception" (148 min) a las 18:00, que la ocupa hasta las 20:43 (148 min + 15 min de limpieza) | Añadir una sesión en la Sala 1 a las 20:45 | Se acepta |
| PA-02 | RN-001 | Igual que PA-01 | Añadir una sesión en la Sala 1 a las 20:30 | Se rechaza por solapamiento |
| PA-03 | RN-002 | "Inception" tiene 4 sesiones el 20/12/2026 | Añadir una quinta sesión el 20/12/2026 | Se rechaza |
| PA-04 | RN-002 | Igual que PA-03 | Añadir una sesión el 21/12/2026 | Se acepta |
| PA-05 | RN-003 | Reserva Pagada para una sesión que empieza a las 18:00 | Cancelarla a las 15:30 | Se acepta y las butacas quedan libres |
| PA-06 | RN-003 | Igual que PA-05 | Cancelarla a las 16:30 | Se rechaza (faltan menos de 2 horas) |
| PA-07 | RN-004 | Sesión con precio de 8,00 € | Reservar 4 butacas | Precio total: 28,80 € (32,00 € − 10 %) |
| PA-08 | RN-004 | Igual que PA-07 | Reservar 3 butacas | Precio total: 24,00 € (sin descuento) |
| PA-09 | RN-005 | El espectador no ha valorado "Inception" | Valorarla con un 4 | Se acepta |
| PA-10 | RN-005 | Igual que PA-09 | Valorarla con un 6 o con un 3,5 | Se rechaza |
| PA-11 | RN-006 | Ninguna | Añadir una sala de capacidad 50 con 50 butacas | Se acepta |
| PA-12 | RN-006 | La Sala 1 tiene capacidad 100 y ya tiene 100 butacas | Añadir una butaca más a la Sala 1 | Se rechaza |
| PA-13 | RN-007 | Sesión con una reserva Pagada | Eliminar la sesión | Se rechaza |
| PA-14 | RN-007 | Sesión sin reservas | Eliminar la sesión | Se acepta |
| PA-15 | RN-008 | "Inception" tiene sesiones programadas | Eliminar la película del catálogo | Se rechaza |
| PA-16 | RN-008 | La Sala 3 no tiene sesiones programadas | Eliminar la sala | Se acepta junto con sus butacas |
| PA-17 | RN-009 | Sesión futura con la butaca de la fila 6, número 5 libre | Reservar esa butaca | Se acepta con estado Pendiente |
| PA-18 | RN-009 | La butaca de la fila 6, número 5 está en una reserva Pagada de esa sesión | Reservar esa butaca | Se rechaza |
| PA-19 | RN-009 | La sesión ya ha comenzado | Reservar cualquier butaca | Se rechaza |

### 4.2. Mapa de historias de usuario (opcional)

| 1. Gestión de Sesiones | 2. Gestión del Catálogo | 3. Gestión de Entradas | 4. Gestión de Salas | 5. Gestión de Valoraciones |
| :--- | :--- | :--- | :--- | :--- |
| • **[RF-01]** Consultar cartelera<br><br>• **[RF-02]** Añadir sesiones<br><br>• **[RF-03]** Eliminar sesiones | • **[RF-04]** Consultar catálogo de películas<br><br>• **[RF-05]** Añadir películas<br><br>• **[RF-06]** Eliminar películas | • **[RF-07]** Consultar mis reservas<br><br>• **[RF-08]** Reservar butacas<br><br>• **[RF-09]** Cancelar reservas | • **[RF-10]** Consultar salas<br><br>• **[RF-11]** Añadir salas<br><br>• **[RF-12]** Eliminar salas | • **[RF-13]** Consultar valoraciones<br><br>• **[RF-14]** Añadir valoraciones<br><br>• **[RF-15]** Eliminar valoraciones |

### 4.3. Requisitos no funcionales (opcional)

#### RNF-01 Tiempo de respuesta del mapa de la sala
- **Como:** Espectador
- **Quiero:** Que las butacas libres de una sesión se muestren en menos de 2 segundos al consultar la cartelera (RF-01) y al reservar (RF-08).
- **Para:** Seleccionar mis butacas de forma fluida y sin interrupciones.

#### RNF-02 Seguridad de las credenciales y los pagos
- **Como:** Espectador
- **Quiero:** Que mis credenciales de acceso y los datos de pago de mis reservas (RF-08) se transmitan mediante protocolos seguros (HTTPS/TLS) y que mi contraseña se almacene cifrada.
- **Para:** Garantizar la confidencialidad de mi información personal y bancaria.

#### RNF-03 Alta disponibilidad de la plataforma
- **Como:** Espectador
- **Quiero:** Que la plataforma web esté disponible el 99,9 % del tiempo.
- **Para:** Poder consultar la cartelera y reservar butacas a cualquier hora, especialmente en días de estreno.

#### RNF-04 Diseño adaptativo
- **Como:** Espectador
- **Quiero:** Que la interfaz se adapte automáticamente al tamaño de pantalla de cualquier dispositivo (móvil, tableta u ordenador).
- **Para:** Consultar la cartelera, reservar y valorar películas desde cualquier dispositivo.

#### RNF-05 Escalabilidad ante picos de demanda
- **Como:** Administrador
- **Quiero:** Que el sistema soporte hasta 1.000 usuarios concurrentes sin que dos reservas simultáneas obtengan la misma butaca (RN-009).
- **Para:** Evitar caídas y sobreventas durante el lanzamiento de películas muy esperadas.

## 5. Modelo conceptual

### 5.1. Diagramas de clases UML

<img width="100%" alt="Modelo Conceptual" src="https://github.com/user-attachments/assets/9a0e8b80-b910-4240-b315-3c0c69ccbe66" />


### 5.2. Escenarios de prueba

#### Escenario 1: Reserva de grupo con descuento e integración de aforo

El espectador "McLovin" realiza el 05/11/2026 una reserva de 4 butacas (fila 1, números 1 a 4) para la sesión del 10/11/2026 a las 18:00 h de la película "Inception" en la Sala 1, con un precio de 10,00 € por butaca. Las butacas pertenecen a la sala de la sesión y no están incluidas en ninguna otra reserva no cancelada (RN-009). Como la reserva incluye 4 butacas, se aplica el descuento de grupo (RN-004), por lo que el precio total derivado `Reserva./precio` es de 36,00 € (40,00 € − 10 %). Tras el pago, la reserva queda en estado PAGADA y la propiedad derivada `Sesion./butacasDisponibles` pasa de 100 a 96.

<img width="100%" alt="Escenario1" src="https://github.com/user-attachments/assets/b9c7f687-3584-43cd-a67a-484c91a8294f" />


#### Escenario 2: Valoración de película y recálculo de nota media

Dos espectadores ("McLovin" y "John Cena") valoran la película "Inception" después de verla, con puntuaciones de 5 y 4 respectivamente (números enteros entre 0 y 5, RN-005). Cada espectador realiza una única valoración de la película (RI-008). La propiedad derivada `Pelicula./notaMedia` se calcula como la media de ambas puntuaciones: (5 + 4) / 2 = 4,5.

<img width="100%" alt="Escenario2" src="https://github.com/user-attachments/assets/3b9387ed-46f3-4474-aed8-c22f1d035b2b" />


## 6. Matrices de trazabilidad

- Matriz de trazabilidad entre los elementos del modelo conceptual y los requisitos de información y reglas de negocio.

|        | Usuario    | Pelicula   | Artista    | Sala/Butaca| Sesión     | Reserva    | Valoración | 
|:-------|:-----------|:-----------|:-----------|:-----------|:-----------|:-----------|:-----------|
| RI-001 | X          |            |            |            |            |            |            |
| RI-002 |            | X          |            |            |            |            |            |
| RI-003 |            | X          | X          |            |            |            |            |
| RI-004 |            |            |            | X          |            |            |            |
| RI-005 |            |            |            | X          |            |            |            |
| RI-006 |            | X          |            | X          | X          |            |            |
| RI-007 | X          |            |            | X          | X          | X          |            |
| RI-008 | X          | X          |            |            |            |            | X          |
| RN-001 |            | X          |            | X          | X          |            |            |
| RN-002 |            | X          |            |            | X          |            |            |
| RN-003 |            |            |            |            | X          | X          |            |
| RN-004 |            |            |            | X          | X          | X          |            |
| RN-005 |            |            |            |            |            |            | X          |
| RN-006 |            |            |            | X          |            |            |            |
| RN-007 |            |            |            |            | X          | X          |            |
| RN-008 |            | X          |            | X          | X          |            |            |
| RN-009 |            |            |            | X          | X          | X          |            |


-- fin entregable 2 --

## 7. Modelo relacional en 3FN

Notación: las claves primarias se indican en **negrita** y las claves foráneas en *cursiva*. Todos los atributos son obligatorios (NOT NULL) salvo que se indique lo contrario.

| Relación | Atributos | Restricciones |
| :--- | :--- | :--- |
| **Usuarios** | **id**, email, contraseña, nombre, apellido, fechaNacimiento, rol | email único; rol ∈ {ESPECTADOR, ADMINISTRADOR} |
| **Peliculas** | **id**, titulo, argumento, duracion, clasificacionEdad | duracion > 0; clasificacionEdad ∈ {TP, +7, +12, +16, +18} |
| **PeliculasGeneros** | **id**, *peliculaId*, genero | *peliculaId* → Peliculas; (peliculaId, genero) único; genero ∈ {ACCION, COMEDIA, DRAMA, CIENCIA_FICCION, TERROR, ANIMACION} |
| **Artistas** | **id**, nombre, apellido, nacionalidad | |
| **Participaciones** | **id**, *peliculaId*, *artistaId* | *peliculaId* → Peliculas; *artistaId* → Artistas; (peliculaId, artistaId) único |
| **Salas** | **id**, numero, capacidad, tipoPantalla | numero único; capacidad > 0 |
| **Butacas** | **id**, *salaId*, fila, numero | *salaId* → Salas; (salaId, fila, numero) único; fila > 0; numero > 0 |
| **Sesiones** | **id**, *peliculaId*, *salaId*, fechaHora, precio | *peliculaId* → Peliculas; *salaId* → Salas; precio ≥ 0 |
| **Reservas** | **id**, codigo, *usuarioId*, *sesionId*, fechaCompra, estado | *usuarioId* → Usuarios; *sesionId* → Sesiones; codigo único; estado ∈ {PENDIENTE, PAGADA, CANCELADA} |
| **ReservaButacas** | **id**, *reservaId*, *butacaId* | *reservaId* → Reservas; *butacaId* → Butacas; (reservaId, butacaId) único |
| **Valoraciones** | **id**, *usuarioId*, *peliculaId*, puntuacion, comentario, fecha | *usuarioId* → Usuarios; *peliculaId* → Peliculas; (usuarioId, peliculaId) único; puntuacion entera entre 0 y 5; comentario admite nulos |

Correspondencia con el modelo conceptual:

- Las asociaciones muchos a muchos generan relaciones propias con su propio **id** y un UNIQUE sobre la pareja de claves foráneas: **PeliculasGeneros** (atributo multivaluado `genero [1..*]`), **Participaciones** (participa) y **ReservaButacas** (incluye).
- Las asociaciones uno a muchos se transforman en claves foráneas en el lado «muchos»: *salaId* en Butacas (contiene) y Sesiones (alberga), *peliculaId* en Sesiones (tiene) y Valoraciones (recibe), *sesionId* en Reservas (correspondeA) y *usuarioId* en Reservas (hace) y Valoraciones (escribe).
- Los atributos derivados no se almacenan, sino que se calculan con funciones: `Pelicula./notaMedia` → `calcular_nota_media`, `Reserva./precio` → `calcular_precio_reserva` y `Sesion./butacasDisponibles` → `calcular_butacas_disponibles`.
- Los enumerados del modelo conceptual (`Genero`, `EstadoReserva` y `ClasificacionEdad`) se transforman en columnas de tipo `ENUM` con los mismos valores.
- Cambio de nombre respecto al modelo conceptual: `codigoReserva` → `codigo`.

### 7.1. Justificación de la estrategia de transformación de jerarquías

El modelo conceptual contiene la jerarquía **Usuario → Espectador | Administrador** (disjunta y total, RI-001). Se ha transformado en **una única relación `Usuarios` con un atributo discriminador `rol`** (estrategia de «tabla única»), porque:

- Las subclases **no tienen atributos propios**; dos tablas adicionales solo contendrían la clave.
- Aunque en el modelo conceptual las asociaciones (hace y escribe) parten de la subclase Espectador, al aplicar la estrategia de tabla única toda la jerarquía se consolida en Usuarios, por lo que Reservas.usuarioId y Valoraciones.usuarioId pueden referenciar directamente a Usuarios(id) mediante claves foráneas simples sin necesidad de joins adicionales.
- La disjunción y la totalidad se garantizan con el atributo `rol` (`ENUM('ESPECTADOR', 'ADMINISTRADOR')`, `NOT NULL`).
- Que **solo los espectadores** reserven y valoren se verifica con los triggers `validar_nueva_reserva` y `valoracion_solo_espectadores`.

## 8. Matriz de trazabilidad MC/SQL

- Matriz de trazabilidad entre los elementos del modelo conceptual y las reglas de negocio, y los elementos del modelo tecnológico (tablas, restricciones, triggers y funciones SQL).

| | Usuario | Película | Artista | Sala | Butaca | Sesión | Reserva | Valoración | RN-001 | RN-002 | RN-003 | RN-004 | RN-005 | RN-006 | RN-007 | RN-008 | RN-009 |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| **TABLA-01 Usuarios** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-02 Peliculas** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-03 PeliculasGeneros** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-04 Artistas** |  |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-05 Participaciones** |  | X | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-06 Salas** |  |  |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-07 Butacas** |  |  |  | X | X |  |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-08 Sesiones** |  | X |  | X |  | X |  |  |  |  |  |  |  |  |  |  |  |
| **TABLA-09 Reservas** | X |  |  |  |  | X | X |  |  |  |  |  |  |  |  |  |  |
| **TABLA-10 ReservaButacas** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |  |  |  |
| **TABLA-11 Valoraciones** | X | X |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |
| **CONST-01 UNIQUE Usuarios.email + CHECK formato email** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-02 CHECK Peliculas.duracion > 0; ENUM clasificación y géneros** |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-03 UNIQUE Salas.numero; CHECK Salas.capacidad > 0** |  |  |  | X |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-04 UNIQUE Butacas(salaId, fila, numero); CHECK Butacas.fila > 0 y numero > 0** |  |  |  | X | X |  |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-05 CHECK Sesiones.precio >= 0** |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |  |  |
| **CONST-06 UNIQUE Reservas.codigo; ENUM estado** |  |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |  |
| **CONST-07 UNIQUE ReservaButacas(reservaId, butacaId)** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |  |  |  |
| **CONST-08 CHECK Valoraciones.puntuacion BETWEEN 0 AND 5** |  |  |  |  |  |  |  | X |  |  |  |  | X |  |  |  |  |
| **CONST-09 UNIQUE Valoraciones(usuarioId, peliculaId)** | X | X |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |
| **CONST-10 FK Sesiones → Peliculas / Salas ON DELETE RESTRICT** |  | X |  | X |  | X |  |  |  |  |  |  |  |  |  | X |  |
| **TRIG-01 usuario_fecha_nacimiento / usuario_fecha_nacimiento_update** | X |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **TRIG-02 aforo_sala_butacas / aforo_sala_capacidad** |  |  |  | X | X |  |  |  |  |  |  |  |  | X |  |  |  |
| **TRIG-03 validar_nueva_sesion / validar_modificacion_sesion → validar_sesion** |  | X |  | X |  | X |  |  | X | X |  |  |  |  |  |  |  |
| **TRIG-04 validar_modificacion_sesion / sesion_con_reservas_activas** |  |  |  |  |  | X | X |  |  |  |  |  |  |  | X |  |  |
| **TRIG-05 validar_nueva_reserva (espectador, sesión futura, estado inicial)** | X |  |  |  |  | X | X |  |  |  |  |  |  |  |  |  | X |
| **TRIG-06 validar_cambio_estado_reserva (transiciones de estado y antelación)** |  |  |  |  |  | X | X |  |  |  | X |  |  |  |  |  |  |
| **TRIG-07 validar_butaca_reserva (butaca de la sala y no ocupada)** |  |  |  | X | X | X | X |  |  |  |  |  |  |  |  |  | X |
| **TRIG-08 butacas_reserva_inmutables / reserva_sin_butacas** |  |  |  |  | X |  | X |  |  |  |  |  |  |  |  |  |  |
| **TRIG-09 valoracion_solo_espectadores** | X |  |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |
| **FN-01 calcular_precio_reserva (descuento de grupo)** |  |  |  |  | X | X | X |  |  |  |  | X |  |  |  |  |  |
| **PROC-01 eliminar_sesion (sesiones con reservas activas)** |  |  |  |  |  | X | X |  |  |  |  |  |  |  | X |  |  |
| **PROC-02 eliminar_pelicula / eliminar_sala (sesiones programadas)** |  | X |  | X |  | X |  |  |  |  |  |  |  |  |  | X |  |
| **PROC-03 crear_valoracion (una valoración por película)** | X | X |  |  |  |  |  | X |  |  |  |  |  |  |  |  |  |

## 9. Scripts

| Script | Contenido |
| :--- | :--- |
| [1.scripts_tablas_restricciones.sql](1.scripts_tablas_restricciones.sql) | Creación de tablas y restricciones |
| [2.scripts_funciones_procedimientos.sql](2.scripts_funciones_procedimientos.sql) | Creación de funciones y procedimientos |
| [3.scripts_cursores_consultas.sql](3.scripts_cursores_consultas.sql) | Cursores y listados de consultas |
| [4.scripts_triggers.sql](4.scripts_triggers.sql) | Creación de triggers |
| [5.script_poblado_tablas.sql](5.script_poblado_tablas.sql) | Inserción de datos de prueba |

Antes de ejecutarlos hay que crear una base de datos vacía (por ejemplo, `cine`) y seleccionarla. Los scripts deben ejecutarse en este orden en un servidor MariaDB.

-- fin entregable 3 --

## Referencias


