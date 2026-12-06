USE observaciudad;
-- Dos validaciones de negocio en la BD. No reemplazan la autenticación HTTP.
DROP TRIGGER IF EXISTS trg_reporte_usuario_activo;
DROP TRIGGER IF EXISTS trg_seguimiento_moderador;
DELIMITER $$

CREATE TRIGGER trg_reporte_usuario_activo
BEFORE INSERT ON reporte
FOR EACH ROW
BEGIN
  DECLARE v_activo TINYINT DEFAULT NULL;
  SELECT activo INTO v_activo
  FROM usuario WHERE id_usuario = NEW.id_usuario;
  IF COALESCE(v_activo, 0) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El reporte requiere un usuario existente y activo';
  END IF;
  IF CHAR_LENGTH(TRIM(NEW.descripcion)) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La descripcion del reporte es obligatoria';
  END IF;
END$$

CREATE TRIGGER trg_seguimiento_moderador
BEFORE INSERT ON seguimiento
FOR EACH ROW
BEGIN
  DECLARE v_perfil VARCHAR(30) DEFAULT NULL;
  DECLARE v_activo TINYINT DEFAULT NULL;
  SELECT perfil, activo INTO v_perfil, v_activo
  FROM usuario WHERE id_usuario = NEW.id_usuario;
  IF COALESCE(v_activo,0)=0 OR
     v_perfil IS NULL OR v_perfil NOT IN ('MODERADOR','ADMINISTRADOR') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo moderadores activos pueden registrar seguimiento';
  END IF;
  IF CHAR_LENGTH(TRIM(NEW.observacion)) = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La observacion no puede estar vacia';
  END IF;
END$$
DELIMITER ;
