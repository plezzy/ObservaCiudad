CREATE DATABASE IF NOT EXISTS observaciudad CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE observaciudad;

CREATE TABLE usuario (
 id_usuario INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 nombre VARCHAR(120) NOT NULL,
 correo VARCHAR(180) NOT NULL UNIQUE,
 perfil ENUM('CIUDADANO','MODERADOR','ADMINISTRADOR') NOT NULL DEFAULT 'CIUDADANO',
 fecha_registro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 activo BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

CREATE TABLE categoria (
 id_categoria SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 nombre VARCHAR(80) NOT NULL UNIQUE,
 descripcion VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE ubicacion (
 id_ubicacion INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 localidad VARCHAR(100) NOT NULL,
 barrio VARCHAR(120) NOT NULL,
 direccion_referencia VARCHAR(255),
 latitud DECIMAL(9,6),
 longitud DECIMAL(9,6),
 CONSTRAINT chk_latitud CHECK (latitud IS NULL OR latitud BETWEEN -90 AND 90),
 CONSTRAINT chk_longitud CHECK (longitud IS NULL OR longitud BETWEEN -180 AND 180),
 CONSTRAINT chk_coordenadas CHECK ((latitud IS NULL AND longitud IS NULL) OR (latitud IS NOT NULL AND longitud IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE estado (
 id_estado TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 nombre VARCHAR(40) NOT NULL UNIQUE,
 descripcion VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE incidente (
 id_incidente INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 titulo VARCHAR(160) NOT NULL,
 descripcion TEXT NOT NULL,
 id_categoria SMALLINT UNSIGNED NOT NULL,
 id_ubicacion INT UNSIGNED NOT NULL,
 id_estado TINYINT UNSIGNED NOT NULL,
 fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 fecha_cierre DATETIME NULL,
 CONSTRAINT fk_inc_categoria FOREIGN KEY(id_categoria) REFERENCES categoria(id_categoria),
 CONSTRAINT fk_inc_ubicacion FOREIGN KEY(id_ubicacion) REFERENCES ubicacion(id_ubicacion),
 CONSTRAINT fk_inc_estado FOREIGN KEY(id_estado) REFERENCES estado(id_estado),
 CONSTRAINT chk_fechas_inc CHECK (fecha_cierre IS NULL OR fecha_cierre >= fecha_creacion)
) ENGINE=InnoDB;

CREATE TABLE reporte (
 id_reporte INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 id_usuario INT UNSIGNED NOT NULL,
 descripcion TEXT NOT NULL,
 fecha_reporte DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 id_ubicacion INT UNSIGNED NOT NULL,
 CONSTRAINT fk_rep_usuario FOREIGN KEY(id_usuario) REFERENCES usuario(id_usuario),
 CONSTRAINT fk_rep_ubicacion FOREIGN KEY(id_ubicacion) REFERENCES ubicacion(id_ubicacion)
) ENGINE=InnoDB;

-- N:M entre observaciones individuales y problemas persistentes
CREATE TABLE reporte_incidente (
 id_reporte INT UNSIGNED NOT NULL,
 id_incidente INT UNSIGNED NOT NULL,
 fecha_asociacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY (id_reporte,id_incidente),
 CONSTRAINT fk_ri_reporte FOREIGN KEY(id_reporte) REFERENCES reporte(id_reporte) ON DELETE CASCADE,
 CONSTRAINT fk_ri_incidente FOREIGN KEY(id_incidente) REFERENCES incidente(id_incidente)
) ENGINE=InnoDB;

CREATE TABLE evidencia (
 id_evidencia INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 id_reporte INT UNSIGNED NOT NULL,
 uri_archivo VARCHAR(500) NOT NULL,
 tipo_mime VARCHAR(100) NOT NULL,
 descripcion VARCHAR(255),
 fecha_carga DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT fk_evi_reporte FOREIGN KEY(id_reporte) REFERENCES reporte(id_reporte) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE historial_estado (
 id_historial BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 id_incidente INT UNSIGNED NOT NULL,
 id_estado_anterior TINYINT UNSIGNED NULL,
 id_estado_nuevo TINYINT UNSIGNED NOT NULL,
 id_usuario_responsable INT UNSIGNED NOT NULL,
 fecha_cambio DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 motivo VARCHAR(500) NOT NULL,
 CONSTRAINT fk_he_incidente FOREIGN KEY(id_incidente) REFERENCES incidente(id_incidente),
 CONSTRAINT fk_he_anterior FOREIGN KEY(id_estado_anterior) REFERENCES estado(id_estado),
 CONSTRAINT fk_he_nuevo FOREIGN KEY(id_estado_nuevo) REFERENCES estado(id_estado),
 CONSTRAINT fk_he_usuario FOREIGN KEY(id_usuario_responsable) REFERENCES usuario(id_usuario)
) ENGINE=InnoDB;

CREATE TABLE seguimiento (
 id_seguimiento INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 id_incidente INT UNSIGNED NOT NULL,
 id_usuario INT UNSIGNED NOT NULL,
 observacion TEXT NOT NULL,
 fecha_seguimiento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 verificado BOOLEAN NOT NULL DEFAULT FALSE,
 CONSTRAINT fk_seg_incidente FOREIGN KEY(id_incidente) REFERENCES incidente(id_incidente),
 CONSTRAINT fk_seg_usuario FOREIGN KEY(id_usuario) REFERENCES usuario(id_usuario)
) ENGINE=InnoDB;

-- Índices de apoyo; además MySQL crea índices para PK, UQ y FK según corresponda
CREATE INDEX idx_ubicacion_zona ON ubicacion(localidad,barrio);
CREATE INDEX idx_incidente_categoria_estado ON incidente(id_categoria,id_estado);
CREATE INDEX idx_historial_incidente_fecha ON historial_estado(id_incidente,fecha_cambio);
