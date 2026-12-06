USE observaciudad;
-- Ejemplos ficticios; ejecutar una sola vez después de crear las tablas.
INSERT INTO usuario(nombre,correo,perfil) VALUES
('Ana Rojas','ana@example.test','CIUDADANO'),('Luis Mora','luis@example.test','CIUDADANO'),
('Laura Diaz','laura@example.test','CIUDADANO'),('Carlos Pinto','carlos@example.test','CIUDADANO'),
('Sofia Gil','sofia@example.test','CIUDADANO'),('Mateo Ruiz','mateo@example.test','CIUDADANO'),
('Camila Leon','camila@example.test','CIUDADANO'),('Daniel Rios','daniel@example.test','CIUDADANO'),
('Elena Suarez','elena@example.test','MODERADOR'),('Andres Vera','andres@example.test','ADMINISTRADOR');
INSERT INTO categoria(nombre,descripcion) VALUES
('Vias','Huecos y deterioro de calzadas'),('Andenes','Deterioro de andenes'),
('Alumbrado','Luminarias'),('Residuos','Basuras'),('Parques','Mobiliario y zonas verdes');
INSERT INTO estado(nombre,descripcion) VALUES
('PENDIENTE','Sin verificacion'),('VERIFICADO','Informacion validada'),
('EN_SEGUIMIENTO','En revision comunitaria'),('RESUELTO','Solucion verificada');
INSERT INTO ubicacion(localidad,barrio,direccion_referencia) VALUES
('Teusaquillo','Ciudad Universitaria','Sector A'),('Teusaquillo','Galerias','Sector B'),
('Chapinero','Chapinero Central','Sector C'),('Chapinero','Marly','Sector D'),
('Suba','Niza','Sector E'),('Suba','Rincon','Sector F'),
('Engativa','Normandia','Sector G'),('Engativa','Minuto de Dios','Sector H'),
('Kennedy','Castilla','Sector I'),('Kennedy','Timiza','Sector J');
INSERT INTO incidente(titulo,descripcion,id_categoria,id_ubicacion,id_estado) VALUES
('Hueco frente al paso','Hueco profundo en calzada',1,1,1),
('Anden irregular','Losas levantadas',2,2,1),
('Luminaria apagada','Falla nocturna de alumbrado',3,3,2),
('Bolsas acumuladas','Acumulacion de residuos',4,4,1),
('Banca danada','Mobiliario deteriorado',5,5,3),
('Calzada agrietada','Fisuras visibles',1,6,1),
('Anden obstruido','Paso peatonal afectado',2,7,2),
('Poste sin luz','Falla de iluminacion',3,8,1),
('Residuos junto a parque','Deposito irregular',4,9,3),
('Juego infantil roto','Estructura deteriorada',5,10,1);
INSERT INTO reporte(id_usuario,descripcion,id_ubicacion) VALUES
(1,'Hueco visible en calle',1),(2,'Observo el mismo hueco',1),
(3,'Anden roto',2),(4,'Falla de luminaria',3),(5,'Residuos sin recoger',4),
(6,'Banca rota',5),(7,'Grietas en pavimento',6),(8,'Anden obstruido',7),
(1,'Iluminacion insuficiente',8),(2,'Basuras acumuladas',9),
(3,'Juego infantil en mal estado',10),(4,'Reporto tanto el anden como el problema de residuos en sectores vecinos',2);
INSERT INTO reporte_incidente(id_reporte,id_incidente) VALUES
(1,1),(2,1),(3,2),(4,3),(5,4),(6,5),(7,6),(8,7),(9,8),(10,9),(11,10),(12,2),(12,4);
INSERT INTO evidencia(id_reporte,uri_archivo,tipo_mime,descripcion) VALUES
(1,'https://example.test/e/1.jpg','image/jpeg','Prueba ficticia'),
(2,'https://example.test/e/2.jpg','image/jpeg','Prueba ficticia'),
(3,'https://example.test/e/3.jpg','image/jpeg','Prueba ficticia'),
(4,'https://example.test/e/4.jpg','image/jpeg','Prueba ficticia'),
(5,'https://example.test/e/5.jpg','image/jpeg','Prueba ficticia'),
(6,'https://example.test/e/6.jpg','image/jpeg','Prueba ficticia'),
(7,'https://example.test/e/7.jpg','image/jpeg','Prueba ficticia'),
(8,'https://example.test/e/8.jpg','image/jpeg','Prueba ficticia'),
(9,'https://example.test/e/9.jpg','image/jpeg','Prueba ficticia'),
(10,'https://example.test/e/10.jpg','image/jpeg','Prueba ficticia');
INSERT INTO seguimiento(id_incidente,id_usuario,observacion,verificado) VALUES
(1,9,'Pendiente de visita',FALSE),(2,9,'Pendiente de visita',FALSE),
(3,9,'Se verifico falla',TRUE),(4,9,'Pendiente de visita',FALSE),
(5,9,'Revision comunitaria',TRUE),(6,9,'Pendiente de visita',FALSE),
(7,9,'Se verifico anden',TRUE),(8,9,'Pendiente de visita',FALSE),
(9,9,'En revision',FALSE),(10,9,'Pendiente de visita',FALSE);
-- El historial se activará con procedimientos/triggers en la siguiente fase.
