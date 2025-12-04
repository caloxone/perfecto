 <?php
 // Configuración de la base de datos
 define('DB_HOST', 'localhost');
 define('DB_USER', 'root');
 define('DB_PASS', '');
 // Base de datos del sistema de atención al cliente de estética
 define('DB_NAME', 'soporte_estetica');
 // Último error de conexión para mostrar mensajes en la UI
 $DB_LAST_ERROR = null;
 
 // Conexión a la base de datos
 function getDBConnection() {
     global $DB_LAST_ERROR;
 
     try {
         $conn = @new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
         if ($conn->connect_error) {
             $DB_LAST_ERROR = "No se pudo conectar con la base de datos: " . $conn->connect_error;
             return null;
         }
         $conn->set_charset("utf8mb4");
         return $conn;
     } catch (Exception $e) {
         $DB_LAST_ERROR = "Error de conexión: " . $e->getMessage();
         return null;
     }
 }
 
 // Obtener el último error de conexión (para mostrar alertas amigables)
 function getDBError()
 {
     global $DB_LAST_ERROR;
     return $DB_LAST_ERROR;
 }
 // Función para ejecutar consultas
 function executeQuery($query, $params = []) {
     global $DB_LAST_ERROR;
 
     $conn = getDBConnection();
 
     if (!$conn) {
         return null;
     }
 
     // Consultas simples
     if (empty($params)) {
         $result = $conn->query($query);
         if ($result === false) {
             $DB_LAST_ERROR = "Error al ejecutar consulta: " . $conn->error;
             $conn->close();
             return null;
         }
 
         $conn->close();
         return $result;
     }
 
     // Consultas preparadas con detección automática de tipos
     $stmt = $conn->prepare($query);
     if (!$stmt) {
         $DB_LAST_ERROR = "Error al preparar consulta: " . $conn->error;
         $conn->close();
         return null;
     }
 
     $types = '';
     foreach ($params as $param) {
         if (is_int($param)) {
             $types .= 'i';
         } elseif (is_float($param) || is_double($param)) {
             $types .= 'd';
         } else {
             $types .= 's';
         }
     }
 
     if (!$stmt->bind_param($types, ...$params)) {
         $DB_LAST_ERROR = "Error al asociar parámetros: " . $stmt->error;
         $stmt->close();
         $conn->close();
         return null;
     }
 
     if (!$stmt->execute()) {
         $DB_LAST_ERROR = "Error al ejecutar consulta preparada: " . $stmt->error;
         $stmt->close();
         $conn->close();
         return null;
     }
 
     $result = $stmt->get_result();
     $stmt->close();
     $conn->close();
 
     return $result;
 }
 
 // Función para obtener un solo registro
 function getSingleRecord($query, $params = []) {
     $result = executeQuery($query, $params);
     if ($result && $result->num_rows > 0) {
         return $result->fetch_assoc();
     }
     return null;
 }
 
 // Función para obtener múltiples registros
 function getMultipleRecords($query, $params = []) {
     $result = executeQuery($query, $params);
     $records = [];
     if ($result) {
         while ($row = $result->fetch_assoc()) {
             $records[] = $row;
         }
     }
     return $records;
 }
 ?>
 
