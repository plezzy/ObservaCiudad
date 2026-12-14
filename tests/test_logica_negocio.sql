-- Pruebas ejecutables sobre una base DESECHABLE recién creada y sembrada.
-- No ejecutar sobre datos reales. El cambio de estado exitoso deja historial.
USE observaciudad;
DROP PROCEDURE IF EXISTS test_logica_negocio;
DELIMITER $$
CREATE PROCEDURE test_logica_negocio()
BEGIN
  DECLARE v_id_reporte INT UNSIGNED DEFAULT NULL;
  DECLARE v_id_seguimiento INT UNSIGNED DEFAULT NULL;
  DECLARE v_antes INT DEFAULT 0;
  DECLARE v_despues INT DEFAULT 0;
  DECLARE v_historial_antes INT DEFAULT 0;
  DECLARE v_error BOOL DEFAULT FALSE;
  DECLARE v_estado INT DEFAULT 0;
  DECLARE v_hist3 INT DEFAULT 0;
  DECLARE v_id_incidente INT UNSIGNED DEFAULT NULL;
  DECLARE v_inc_antes INT DEFAULT 0;

  -- Dos funciones sobre datos semilla.
  IF fn_total_reportes_incidente(1) <> 2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo funcion total reportes';
  END IF;
  IF fn_total_reportes_incidente(999999) IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo funcion incidente inexistente';
  END IF;
  IF fn_dias_abierto_incidente(1) < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo dias abierto';
  END IF;

  -- Procedimiento transaccional 1: caso válido y limpieza.
  CALL sp_registrar_reporte(1,1,'Reporte positivo de prueba',1,v_id_reporte);
  IF v_id_reporte IS NULL OR
     (SELECT COUNT(*) FROM reporte_incidente WHERE id_reporte=v_id_reporte AND id_incidente=1) <> 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo alta atomica de reporte';
  END IF;
  DELETE FROM reporte WHERE id_reporte=v_id_reporte;

  -- Procedimiento transaccional 1: la FK falla DESPUES de insertar reporte.
  SELECT COUNT(*) INTO v_antes FROM reporte;
  -- MySQL no copia un parametro OUT cuando el procedimiento termina con error;
  -- se inicializa el valor local antes de probar el caso negativo.
  SET v_id_reporte=NULL;
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    CALL sp_registrar_reporte(1,1,'Se debe revertir',999999,v_id_reporte);
  END;
  SELECT COUNT(*) INTO v_despues FROM reporte;
  IF NOT v_error OR v_antes<>v_despues OR v_id_reporte IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo rollback de reporte';
  END IF;

  -- Trigger: se impide seguimiento por ciudadano.
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    INSERT INTO seguimiento(id_incidente,id_usuario,observacion,verificado)
      VALUES(1,1,'No autorizado',FALSE);
  END;
  IF NOT v_error THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo trigger de moderador';
  END IF;

  -- Trigger: se impide crear reporte por usuario inactivo.
  UPDATE usuario SET activo=FALSE WHERE id_usuario=8;
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    INSERT INTO reporte(id_usuario,id_ubicacion,descripcion)
      VALUES(8,1,'No autorizado');
  END;
  UPDATE usuario SET activo=TRUE WHERE id_usuario=8;
  IF NOT v_error THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo trigger usuario activo';
  END IF;

  -- Procedimiento transaccional 2: transición inválida NO cambia estado ni historial.
  SELECT COUNT(*) INTO v_historial_antes FROM historial_estado WHERE id_incidente=1;
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    CALL sp_cambiar_estado_incidente(1,4,9,'Salto de estado prohibido');
  END;
  SELECT id_estado INTO v_estado FROM incidente WHERE id_incidente=1;
  IF NOT v_error OR v_estado<>1 OR
     (SELECT COUNT(*) FROM historial_estado WHERE id_incidente=1)<>v_historial_antes THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo rollback del estado';
  END IF;

  -- Sin verificación no se puede marcar RESUELTO aun desde EN_SEGUIMIENTO.
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    CALL sp_cambiar_estado_incidente(9,4,9,'Falta verificacion');
  END;
  IF NOT v_error OR (SELECT id_estado FROM incidente WHERE id_incidente=9)<>3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo validacion de resolucion';
  END IF;

  -- SP3 y SP2 positivos: semilla #3 VERIFICADO con seguimiento verificado.
  CALL sp_registrar_seguimiento(3,9,'Seguimiento de prueba',TRUE,v_id_seguimiento);
  IF v_id_seguimiento IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo procedimiento seguimiento';
  END IF;
  SELECT COUNT(*) INTO v_hist3 FROM historial_estado WHERE id_incidente=3;
  CALL sp_cambiar_estado_incidente(3,3,9,'Inicio del seguimiento');
  CALL sp_cambiar_estado_incidente(3,4,9,'Solucion confirmada');
  IF (SELECT id_estado FROM incidente WHERE id_incidente=3)<>4 OR
     (SELECT COUNT(*) FROM historial_estado WHERE id_incidente=3)<>v_hist3+2 OR
     (SELECT fecha_cierre FROM incidente WHERE id_incidente=3) IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo cambio estado/historial';
  END IF;

  -- Procedimiento transaccional 4: alta de incidente + historial + asociación.
  CALL sp_crear_incidente('Incidente de prueba','Creado por la suite',1,1,9,1,v_id_incidente);
  IF v_id_incidente IS NULL OR
     (SELECT id_estado FROM incidente WHERE id_incidente=v_id_incidente)<>1 OR
     (SELECT COUNT(*) FROM historial_estado WHERE id_incidente=v_id_incidente AND id_estado_anterior IS NULL)<>1 OR
     (SELECT COUNT(*) FROM reporte_incidente WHERE id_incidente=v_id_incidente AND id_reporte=1)<>1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo alta atomica de incidente';
  END IF;

  -- Procedimiento 4: reporte inexistente revierte incidente e historial.
  SELECT COUNT(*) INTO v_inc_antes FROM incidente;
  SELECT COUNT(*) INTO v_historial_antes FROM historial_estado;
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    CALL sp_crear_incidente('Debe revertirse','Reporte inexistente',1,1,9,999999,v_id_incidente);
  END;
  IF NOT v_error OR (SELECT COUNT(*) FROM incidente)<>v_inc_antes OR
     (SELECT COUNT(*) FROM historial_estado)<>v_historial_antes THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo rollback de incidente';
  END IF;

  -- Procedimiento 4: un ciudadano no puede crear incidentes.
  SET v_error=FALSE;
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_error=TRUE;
    CALL sp_crear_incidente('No autorizado','Ciudadano',1,1,1,NULL,v_id_incidente);
  END;
  IF NOT v_error THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fallo permiso alta incidente';
  END IF;

  SELECT 'OK: funciones, 2 triggers, 4 procedimientos y casos transaccionales' AS resultado;
END$$
DELIMITER ;
CALL test_logica_negocio();
DROP PROCEDURE test_logica_negocio;
