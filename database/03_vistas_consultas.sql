USE observaciudad;
CREATE OR REPLACE VIEW vw_incidentes_con_reportes AS
 SELECT i.id_incidente,i.titulo,c.nombre categoria,e.nombre estado,COUNT(ri.id_reporte) total_reportes
 FROM incidente i JOIN categoria c ON c.id_categoria=i.id_categoria
 JOIN estado e ON e.id_estado=i.id_estado
 LEFT JOIN reporte_incidente ri ON ri.id_incidente=i.id_incidente
 GROUP BY i.id_incidente,i.titulo,c.nombre,e.nombre;

CREATE OR REPLACE VIEW vw_pendientes_por_zona AS
 SELECT u.localidad,u.barrio,COUNT(*) incidentes_pendientes
 FROM incidente i JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
 JOIN estado e ON e.id_estado=i.id_estado
 WHERE e.nombre='PENDIENTE' GROUP BY u.localidad,u.barrio;

CREATE OR REPLACE VIEW vw_resumen_por_categoria AS
 SELECT c.id_categoria,c.nombre categoria,COUNT(i.id_incidente) total_incidentes
 FROM categoria c LEFT JOIN incidente i ON i.id_categoria=c.id_categoria
 GROUP BY c.id_categoria,c.nombre;

-- Q1. Total de incidentes por categoría (JOIN, agregado)
SELECT c.nombre,COUNT(i.id_incidente) total FROM categoria c
LEFT JOIN incidente i ON i.id_categoria=c.id_categoria
GROUP BY c.id_categoria,c.nombre ORDER BY total DESC;

-- Q2. Localidades con más incidentes (JOIN, agregado)
SELECT u.localidad,COUNT(*) total FROM incidente i
JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
GROUP BY u.localidad ORDER BY total DESC;

-- Q3. Reportes por incidente (JOIN, agregado)
SELECT i.id_incidente,i.titulo,COUNT(ri.id_reporte) reportes FROM incidente i
LEFT JOIN reporte_incidente ri ON ri.id_incidente=i.id_incidente
GROUP BY i.id_incidente,i.titulo ORDER BY reportes DESC;

-- Q4. Usuarios que más reportan, de cualquier perfil (JOIN, agregado)
SELECT us.id_usuario,us.nombre,COUNT(r.id_reporte) reportes FROM usuario us
LEFT JOIN reporte r ON r.id_usuario=us.id_usuario
GROUP BY us.id_usuario,us.nombre ORDER BY reportes DESC;

-- Q5. Incidentes pendientes con su ubicación (JOIN)
SELECT i.id_incidente,i.titulo,u.localidad,u.barrio FROM incidente i
JOIN estado e ON e.id_estado=i.id_estado JOIN ubicacion u ON u.id_ubicacion=i.id_ubicacion
WHERE e.nombre='PENDIENTE';

-- Q6. Seguimientos verificados (JOIN)
SELECT s.id_seguimiento,i.titulo,us.nombre,s.fecha_seguimiento FROM seguimiento s
JOIN incidente i ON i.id_incidente=s.id_incidente JOIN usuario us ON us.id_usuario=s.id_usuario
WHERE s.verificado=TRUE;

-- Q7. Reportes sobre múltiples incidentes (JOIN, GROUP BY, HAVING)
SELECT r.id_reporte,COUNT(*) incidentes FROM reporte r
JOIN reporte_incidente ri ON ri.id_reporte=r.id_reporte
GROUP BY r.id_reporte HAVING COUNT(*)>1;

-- Q8. Incidentes sin evidencia asociada de ningún tipo (NOT EXISTS)
SELECT i.id_incidente,i.titulo FROM incidente i WHERE NOT EXISTS (
 SELECT 1 FROM reporte_incidente ri JOIN evidencia ev ON ev.id_reporte=ri.id_reporte
 WHERE ri.id_incidente=i.id_incidente);
