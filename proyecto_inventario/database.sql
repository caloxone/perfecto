 -- ============================================
 -- SISTEMA DE ATENCIÓN AL CLIENTE - PRODUCTOS DE ESTÉTICA
 -- Esquema SQL compatible con MySQL / MariaDB
 -- Incluye seguridad, catálogo de productos, tickets, chat y calificaciones
 -- ============================================
 
 CREATE DATABASE IF NOT EXISTS soporte_estetica;
 USE soporte_estetica;
 
 SET FOREIGN_KEY_CHECKS = 0;
 
 -- ---------------------------------------------------------
 -- 1. SEGURIDAD Y USUARIOS
 -- ---------------------------------------------------------
 
 CREATE TABLE roles (
   id INT AUTO_INCREMENT PRIMARY KEY,
   nombre VARCHAR(50) NOT NULL UNIQUE,
   descripcion TEXT
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE usuarios (
   id INT AUTO_INCREMENT PRIMARY KEY,
   nombre_usuario VARCHAR(50) NOT NULL UNIQUE,
   correo VARCHAR(120) NOT NULL UNIQUE,
   telefono VARCHAR(20),
   contrasenia_hash VARCHAR(255) NOT NULL,
   nombre_completo VARCHAR(120),
   rol_id INT NOT NULL,
   estado ENUM('activo','inactivo') DEFAULT 'activo',
   fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (rol_id) REFERENCES roles(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE password_resets (
   id INT AUTO_INCREMENT PRIMARY KEY,
   usuario_id INT NOT NULL,
   token VARCHAR(255) NOT NULL,
   fecha_expiracion DATETIME NOT NULL,
   usado TINYINT(1) DEFAULT 0,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 -- ---------------------------------------------------------
 -- 2. CATÁLOGO DE PRODUCTOS ESTÉTICOS
 -- ---------------------------------------------------------
 
 CREATE TABLE categorias_productos (
   id INT AUTO_INCREMENT PRIMARY KEY,
   nombre VARCHAR(80) NOT NULL,
   descripcion TEXT,
   slug VARCHAR(80) UNIQUE
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE productos_esteticos (
   id INT AUTO_INCREMENT PRIMARY KEY,
   codigo VARCHAR(30) UNIQUE,
   nombre VARCHAR(150) NOT NULL,
   marca VARCHAR(80),
   tipo VARCHAR(80),
   descripcion TEXT,
   uso_estetico TEXT,
   contraindicaciones TEXT,
   tipo_piel ENUM('seca','mixta','grasa','sensible','todas') DEFAULT 'todas',
   precio DECIMAL(12,2) DEFAULT 0,
   stock INT DEFAULT 0,
   alerta_stock_minimo INT DEFAULT 0,
   categoria_id INT,
   fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (categoria_id) REFERENCES categorias_productos(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE productos_media (
   id INT AUTO_INCREMENT PRIMARY KEY,
   producto_id INT NOT NULL,
   url VARCHAR(255) NOT NULL,
   tipo ENUM('imagen','video') DEFAULT 'imagen',
   titulo VARCHAR(150),
   FOREIGN KEY (producto_id) REFERENCES productos_esteticos(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 -- ---------------------------------------------------------
 -- 3. TICKETS Y MENSAJES
 -- ---------------------------------------------------------
 
 CREATE TABLE tickets (
   id INT AUTO_INCREMENT PRIMARY KEY,
   codigo VARCHAR(20) NOT NULL UNIQUE,
   usuario_id INT NOT NULL,
   agente_id INT NULL,
   producto_id INT NULL,
   tipo ENUM('consulta','reclamo','soporte') NOT NULL,
   prioridad ENUM('alta','media','baja') DEFAULT 'media',
   estado ENUM('pendiente','en_proceso','resuelto','cerrado','reabierto') DEFAULT 'pendiente',
   canal ENUM('web','chat','whatsapp','email') DEFAULT 'web',
   asunto VARCHAR(200) NOT NULL,
   descripcion TEXT,
   fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   fecha_cierre TIMESTAMP NULL,
   FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
   FOREIGN KEY (agente_id) REFERENCES usuarios(id),
   FOREIGN KEY (producto_id) REFERENCES productos_esteticos(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE ticket_mensajes (
   id INT AUTO_INCREMENT PRIMARY KEY,
   ticket_id INT NOT NULL,
   remitente_id INT NOT NULL,
   mensaje TEXT,
   tipo_mensaje ENUM('texto','sistema') DEFAULT 'texto',
   visible_para_cliente TINYINT(1) DEFAULT 1,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (ticket_id) REFERENCES tickets(id),
   FOREIGN KEY (remitente_id) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE ticket_adjuntos (
   id INT AUTO_INCREMENT PRIMARY KEY,
   mensaje_id INT NOT NULL,
   url VARCHAR(255) NOT NULL,
   tipo_archivo VARCHAR(50),
   tamanio_bytes BIGINT,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (mensaje_id) REFERENCES ticket_mensajes(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE ticket_eventos (
   id INT AUTO_INCREMENT PRIMARY KEY,
   ticket_id INT NOT NULL,
   accion VARCHAR(100) NOT NULL,
   detalle TEXT,
   creado_por INT NULL,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (ticket_id) REFERENCES tickets(id),
   FOREIGN KEY (creado_por) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 -- ---------------------------------------------------------
 -- 4. CHAT EN LÍNEA (OPCIONAL)
 -- ---------------------------------------------------------
 
 CREATE TABLE chat_sesiones (
   id INT AUTO_INCREMENT PRIMARY KEY,
   usuario_id INT NOT NULL,
   agente_id INT NULL,
   estado ENUM('activa','cerrada') DEFAULT 'activa',
   inicio TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   fin TIMESTAMP NULL,
   FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
   FOREIGN KEY (agente_id) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE chat_mensajes (
   id INT AUTO_INCREMENT PRIMARY KEY,
   sesion_id INT NOT NULL,
   remitente ENUM('cliente','agente','sistema') NOT NULL,
   mensaje TEXT,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (sesion_id) REFERENCES chat_sesiones(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 -- ---------------------------------------------------------
 -- 5. CALIFICACIONES Y NOTIFICACIONES
 -- ---------------------------------------------------------
 
 CREATE TABLE calificaciones (
   id INT AUTO_INCREMENT PRIMARY KEY,
   ticket_id INT NOT NULL,
   usuario_id INT NOT NULL,
   agente_id INT NULL,
   estrellas TINYINT NOT NULL CHECK (estrellas BETWEEN 1 AND 5),
   comentario TEXT,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (ticket_id) REFERENCES tickets(id),
   FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
   FOREIGN KEY (agente_id) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 CREATE TABLE notificaciones (
   id INT AUTO_INCREMENT PRIMARY KEY,
   usuario_id INT NOT NULL,
   titulo VARCHAR(150) NOT NULL,
   mensaje TEXT,
   canal ENUM('email','whatsapp','push') DEFAULT 'email',
   leido TINYINT(1) DEFAULT 0,
   creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 -- ---------------------------------------------------------
 -- 6. FAQ Y CONTENIDO DE AYUDA
 -- ---------------------------------------------------------
 
 CREATE TABLE faq (
   id INT AUTO_INCREMENT PRIMARY KEY,
   pregunta VARCHAR(200) NOT NULL,
   respuesta TEXT NOT NULL,
   categoria VARCHAR(80),
   orden INT DEFAULT 0,
   activo TINYINT(1) DEFAULT 1
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
 
 SET FOREIGN_KEY_CHECKS = 1;
 
 -- ---------------------------------------------------------
 -- DATOS INICIALES
 -- ---------------------------------------------------------
 
 INSERT INTO roles (nombre, descripcion) VALUES
 ('Administrador', 'Acceso total al sistema'),
 ('Agente', 'Atiende tickets y chat de clientes'),
 ('Cliente', 'Abre tickets y consulta productos');
 
 -- Usuario administrador (password: admin123)
 INSERT INTO usuarios (nombre_usuario, correo, telefono, contrasenia_hash, nombre_completo, rol_id) VALUES
 ('admin', 'admin@soporte-estetica.com', ' 000000000', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'Administrador Estética', 1);
 
 -- Categorías de ejemplo
 INSERT INTO categorias_productos (nombre, descripcion, slug) VALUES
 ('Maquillaje', 'Bases, correctores y productos de color', 'maquillaje'),
 ('Cuidado Facial', 'Cremas, sérums y tratamientos', 'cuidado-facial'),
 ('Cuidado Corporal', 'Hidratantes y exfoliantes corporales', 'cuidado-corporal'),
 ('Equipos Estéticos', 'Dispositivos de uso profesional o doméstico', 'equipos-esteticos');
 
 -- Productos de ejemplo
 INSERT INTO productos_esteticos (codigo, nombre, marca, tipo, descripcion, uso_estetico, contraindicaciones, tipo_piel, precio, stock, alerta_stock_minimo, categoria_id) VALUES
 ('PRD-001', 'Sérum Facial Ácido Hialurónico', 'GlowSkin', 'Sérum', 'Hidratación intensa y efecto relleno', 'Aplicar 2-3 gotas sobre el rostro limpio, día y noche', 'No usar en piel irritada. Suspender ante enrojecimiento', 'todas', 25.50, 120, 10, 2),
 ('PRD-002', 'Base de Maquillaje Luminosidad', 'BellezaPro', 'Base líquida', 'Cobertura media con acabado natural', 'Aplicar con esponja o brocha para un acabado uniforme', 'Evitar contacto con ojos. Realizar prueba de parche', 'mixta', 18.90, 80, 8, 1);
 
 -- FAQ de ejemplo
 INSERT INTO faq (pregunta, respuesta, categoria, orden) VALUES
 ('¿Cómo abro un ticket de reclamo?', 'Ingresa a Soporte > Nuevo Ticket, selecciona tipo "Reclamo", prioridad y describe el problema.', 'Tickets', 1),
 ('¿Puedo adjuntar fotos o videos?', 'Sí, al crear o responder un ticket puedes subir imágenes o videos como evidencia.', 'Tickets', 2),
 ('¿Cómo veo el estado de mi solicitud?', 'Desde la sección "Mis tickets" encontrarás el estado (Pendiente, En proceso, Resuelto o Cerrado).', 'Seguimiento', 3);
