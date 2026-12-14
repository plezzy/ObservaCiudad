USE observaciudad;
-- Importante: los procedimientos 1, 2 y 4 administran sus propias transacciones.
-- No deben llamarse dentro de otra transaccion que el backend espere controlar.
DROP PROCEDURE IF EXISTS sp_registrar_reporte;
DROP PROCEDURE IF EXISTS sp_cambiar_estado_incidente;
DROP PROCEDURE IF EXISTS sp_registrar_seguimiento;
DROP PROCEDURE IF EXISTS sp_crear_incidente;
DELIMITER $$

-- SP1: crea un reporte y lo asocia a un incidente de forma atómica.
-- La FK en reporte_incidente puede fallar después de insertar el reporte;
-- el EXIT HANDLER debe revertir AMBAS operaciones.
CREATE PROCEDURE sp_registrar_reporte(
  IN p_id_usuario INT UNSIGNED,
  IN p_id_ubicacion INT UNSIGNED,
  IN p_descripcion TEXT,
  IN p_id_incidente INT UNSIGNED,
  OUT p_id_reporte INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_usuario_activo TINYINT DEFAULT NULL;
  DECLARE v_incidente INT UNSIGNED DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_id_reporte = NULL;
    RESIGNAL;
  END;

  SET p_id_reporte = NULL;
  START TRANSACTION;
  SELECT activo INTO v_usuario_activo FROM usuario
    WHERE id_usuario = p_id_usuario FOR UPDATE;
  IF COALESCE(v_usuario_activo,0) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Usuario inexistente o inactivo';
  END IF;
  IF p_descripcion IS NULL OR CHAR_LENGTH(TRIM(p_descripcion))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Descripcion obligatoria';
  END IF;

  INSERT INTO reporte(id_usuario, id_ubicacion, descripcion)
  VALUES(p_id_usuario, p_id_ubicacion, p_descripcion);
  SET p_id_reporte = LAST_INSERT_ID();

  -- Si el incidente no existe, la FK falla después del INSERT anterior:
  -- el handler deshace la creación del reporte.
  INSERT INTO reporte_incidente(id_reporte,id_incidente)
  VALUES(p_id_reporte,p_id_incidente);
  COMMIT;
END$$

-- SP2: cambia el estado y registra el historial en UNA transacción.
-- Flujo: PENDIENTE -> VERIFICADO -> EN_SEGUIMIENTO -> RESUELTO.
CREATE PROCEDURE sp_cambiar_estado_incidente(
  IN p_id_incidente INT UNSIGNED,
  IN p_id_estado_nuevo TINYINT UNSIGNED,
  IN p_id_responsable INT UNSIGNED,
  IN p_motivo VARCHAR(500)
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_anterior TINYINT UNSIGNED DEFAULT NULL;
  DECLARE v_nombre_anterior VARCHAR(40) DEFAULT NULL;
  DECLARE v_nombre_nuevo VARCHAR(40) DEFAULT NULL;
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  DECLARE v_verificaciones INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SELECT perfil,activo INTO v_perfil,v_activo
    FROM usuario WHERE id_usuario=p_id_responsable FOR UPDATE;
  IF COALESCE(v_activo,0)=0 OR v_perfil IS NULL OR
    v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Responsable sin permisos';
  END IF;
  IF p_motivo IS NULL OR CHAR_LENGTH(TRIM(p_motivo))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Motivo obligatorio';
  END IF;
  SELECT id_estado INTO v_anterior FROM incidente
    WHERE id_incidente=p_id_incidente FOR UPDATE;
  IF v_anterior IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Incidente inexistente';
  END IF;
  SELECT nombre INTO v_nombre_anterior FROM estado
    WHERE id_estado=v_anterior;
  SELECT nombre INTO v_nombre_nuevo FROM estado
    WHERE id_estado=p_id_estado_nuevo;
  IF v_nombre_nuevo IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Estado destino inexistente';
  END IF;
  IF NOT (
    (v_nombre_anterior='PENDIENTE' AND v_nombre_nuevo='VERIFICADO') OR
    (v_nombre_anterior='VERIFICADO' AND v_nombre_nuevo='EN_SEGUIMIENTO') OR
    (v_nombre_anterior='EN_SEGUIMIENTO' AND v_nombre_nuevo='RESUELTO')
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Transicion de estado invalida';
  END IF;

  IF v_nombre_nuevo='RESUELTO' THEN
    SELECT COUNT(*) INTO v_verificaciones FROM seguimiento
      WHERE id_incidente=p_id_incidente AND verificado=TRUE;
    IF v_verificaciones=0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Se requiere un seguimiento verificado';
    END IF;
  END IF;
  UPDATE incidente
    SET id_estado=p_id_estado_nuevo,
        fecha_cierre=IF(v_nombre_nuevo='RESUELTO',CURRENT_TIMESTAMP,NULL)
    WHERE id_incidente=p_id_incidente;
  INSERT INTO historial_estado(
    id_incidente,id_estado_anterior,id_estado_nuevo,
    id_usuario_responsable,motivo
  ) VALUES(
    p_id_incidente,v_anterior,p_id_estado_nuevo,p_id_responsable,p_motivo
  );
  COMMIT;
END$$

-- SP3: seguimiento por parte de moderador; trigger refuerza la validación.
CREATE PROCEDURE sp_registrar_seguimiento(
  IN p_id_incidente INT UNSIGNED,
  IN p_id_usuario INT UNSIGNED,
  IN p_observacion TEXT,
  IN p_verificado BOOLEAN,
  OUT p_id_seguimiento INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  SET p_id_seguimiento=NULL;
  INSERT INTO seguimiento(id_incidente,id_usuario,observacion,verificado)
  VALUES(p_id_incidente,p_id_usuario,p_observacion,COALESCE(p_verificado,FALSE));
  SET p_id_seguimiento=LAST_INSERT_ID();
END$$
-- SP4: crea un incidente en estado PENDIENTE, registra su alta en el
-- historial y, opcionalmente, lo asocia a un reporte existente (N:M).
-- Todo ocurre en una transacción: si falla cualquier paso se revierte.
CREATE PROCEDURE sp_crear_incidente(
  IN p_titulo VARCHAR(160),
  IN p_descripcion TEXT,
  IN p_id_categoria SMALLINT UNSIGNED,
  IN p_id_ubicacion INT UNSIGNED,
  IN p_id_responsable INT UNSIGNED,
  IN p_id_reporte INT UNSIGNED,
  OUT p_id_incidente INT UNSIGNED
)
SQL SECURITY DEFINER
BEGIN
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  DECLARE v_pendiente TINYINT UNSIGNED DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_id_incidente = NULL;
    RESIGNAL;
  END;

  SET p_id_incidente = NULL;
  START TRANSACTION;
  SELECT perfil,activo INTO v_perfil,v_activo
    FROM usuario WHERE id_usuario=p_id_responsable FOR UPDATE;
  IF COALESCE(v_activo,0)=0 OR v_perfil IS NULL OR
    v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Responsable sin permisos';
  END IF;
  IF p_titulo IS NULL OR CHAR_LENGTH(TRIM(p_titulo))=0 OR
     p_descripcion IS NULL OR CHAR_LENGTH(TRIM(p_descripcion))=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Titulo y descripcion obligatorios';
  END IF;
  SELECT id_estado INTO v_pendiente FROM estado WHERE nombre='PENDIENTE';
  IF v_pendiente IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Catalogo de estados incompleto';
  END IF;

  -- Las FK de categoria y ubicacion rechazan valores inexistentes.
  INSERT INTO incidente(titulo,descripcion,id_categoria,id_ubicacion,id_estado)
  VALUES(p_titulo,p_descripcion,p_id_categoria,p_id_ubicacion,v_pendiente);
  SET p_id_incidente = LAST_INSERT_ID();

  INSERT INTO historial_estado(
    id_incidente,id_estado_anterior,id_estado_nuevo,id_usuario_responsable,motivo
  ) VALUES(p_id_incidente,NULL,v_pendiente,p_id_responsable,'Registro inicial del incidente');

  -- Si el reporte no existe, la FK falla y se revierte todo lo anterior.
  IF p_id_reporte IS NOT NULL THEN
    INSERT INTO reporte_incidente(id_reporte,id_incidente)
    VALUES(p_id_reporte,p_id_incidente);
  END IF;
  COMMIT;
END$$
DELIMITER ;
