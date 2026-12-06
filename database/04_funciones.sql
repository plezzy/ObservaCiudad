USE observaciudad;
-- Requiere permisos CREATE ROUTINE. En MySQL con binary logging pueden
-- aplicarse restricciones administrativas adicionales a funciones almacenadas.
DROP FUNCTION IF EXISTS fn_total_reportes_incidente;
DROP FUNCTION IF EXISTS fn_dias_abierto_incidente;
DELIMITER $$

CREATE FUNCTION fn_total_reportes_incidente(p_id_incidente INT UNSIGNED)
RETURNS INT UNSIGNED
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_existe INT DEFAULT 0;
  DECLARE v_total INT UNSIGNED DEFAULT 0;
  SELECT COUNT(*) INTO v_existe FROM incidente WHERE id_incidente = p_id_incidente;
  IF v_existe = 0 THEN
    RETURN NULL;
  END IF;
  SELECT COUNT(*) INTO v_total FROM reporte_incidente
    WHERE id_incidente = p_id_incidente;
  RETURN v_total;
END$$

CREATE FUNCTION fn_dias_abierto_incidente(p_id_incidente INT UNSIGNED)
RETURNS INT
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_fecha_inicio DATETIME DEFAULT NULL;
  DECLARE v_fecha_fin DATETIME DEFAULT NULL;
  SELECT fecha_creacion, fecha_cierre INTO v_fecha_inicio, v_fecha_fin
  FROM incidente WHERE id_incidente = p_id_incidente;
  IF v_fecha_inicio IS NULL THEN RETURN NULL; END IF;
  RETURN DATEDIFF(COALESCE(DATE(v_fecha_fin), CURRENT_DATE()), DATE(v_fecha_inicio));
END$$
DELIMITER ;
