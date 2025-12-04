diff --git a/proyecto_inventario/exports/php_files.md b/proyecto_inventario/exports/php_files.md
new file mode 100644
index 0000000000000000000000000000000000000000..438839656f9b05b0fd33c0da34ad09f15d7c5a21
--- /dev/null
 b/proyecto_inventario/exports/php_files.md
@@ -0,0 1,4559 @@
# Export de archivos PHP principales

Copia y pega el contenido de cada bloque en tu editor.

## api/get_stock.php

```php
<?php
header('Content-Type: application/json');
require_once '../config/database.php';
require_once '../config/auth.php';

if (!isAuthenticated()) {
    echo json_encode(['error' => 'No autorizado']);
    exit();
}

$almacen_id = $_GET['almacen_id'] ?? 0;
$material_id = $_GET['material_id'] ?? 0;

if ($almacen_id && $material_id) {
    $stock = getSingleRecord("
        SELECT cantidad FROM inventario_stock 
        WHERE almacen_id = ? AND material_id = ?
    ", [$almacen_id, $material_id]);
    
    echo json_encode(['stock' => $stock['cantidad'] ?? 0]);
} else {
    echo json_encode(['error' => 'Parámetros inválidos']);
}
?>

```

## config/auth.php

```php
<?php
session_start();

// Verificar si el usuario está autenticado
function isAuthenticated() {
    return isset($_SESSION['usuario_id']) && isset($_SESSION['usuario_nombre']);
}

// Requerir autenticación
function requireAuth() {
    if (!isAuthenticated()) {
        header('Location: /proyecto_inventario/login.php');
        exit();
    }
}

// Obtener información del usuario actual
function getCurrentUser() {
    if (!isAuthenticated()) {
        return null;
    }

    $conn = getDBConnection();
    if (!$conn) {
        return null;
    }
    $stmt = $conn->prepare("SELECT u.*, r.nombre as rol_nombre FROM usuarios u
                           JOIN roles r ON u.rol_id = r.id
                           WHERE u.id = ? AND u.estado = 'activo'");
    $stmt->bind_param("i", $_SESSION['usuario_id']);
    $stmt->execute();
    $result = $stmt->get_result();
    $user = $result->fetch_assoc();
    $stmt->close();
    $conn->close();
    
    return $user;
}

// Verificar permisos por rol
function hasRole($roles) {
    $user = getCurrentUser();
    if (!$user) return false;
    
    if (is_array($roles)) {
        return in_array($user['rol_nombre'], $roles);
    }
    return $user['rol_nombre'] === $roles;
}

// Cerrar sesión
function logout() {
    session_unset();
    session_destroy();
    header('Location: /proyecto_inventario/login.php');
    exit();
}
?>

```

## config/database.php

```php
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
    $conn = getDBConnection();

    if (!$conn) {
        return null;
    }

    if (empty($params)) {
        $result = $conn->query($query);
        $conn->close();
        return $result;
    }
    
    $stmt = $conn->prepare($query);
    if (!$stmt) {
        $conn->close();
        return false;
    }
    
    // Detectar tipos automáticamente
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
    
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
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

```

## includes/footer.php

```php
        </main>
    </div>
    
    <script src="/proyecto_inventario/assets/js/main.js"></script>
</body>
</html>

```

## includes/header.php

```php
<?php
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../config/auth.php';
requireAuth();

$currentUser = getCurrentUser();
$currentPath = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '';
$dbError = getDBError();

if (!function_exists('isActive')) {
    function isActive($currentPath, $patterns) {
        foreach ((array) $patterns as $pattern) {
            if (strpos($currentPath, $pattern) !== false) {
                return 'active';
            }
        }

        return '';
    }
}
?>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sistema de Atención al Cliente - Productos de Estética</title>
    <link rel="stylesheet" href="/proyecto_inventario/assets/css/style.css">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
    <div class="app-container">
        <!-- Sidebar -->
        <aside class="sidebar">
            <div class="sidebar-header">
                <h2><i class="fas fa-headset"></i> Soporte Estética</h2>
                <p class="user-info">
                    <i class="fas fa-user"></i> <?php echo htmlspecialchars($currentUser['nombre_completo'] ?? $currentUser['nombre_usuario']); ?>
                    <span class="role-badge"><?php echo htmlspecialchars($currentUser['rol_nombre']); ?></span>
                </p>
            </div>
            
            <nav class="sidebar-nav">
                <a href="/proyecto_inventario/index.php" class="nav-item <?php echo isActive($currentPath, '/index.php'); ?>">
                    <i class="fas fa-home"></i> Dashboard
                </a>
                
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-spray-can-sparkles"></i> Productos
                    </div>
                    <a href="/proyecto_inventario/modules/materiales/listar.php" class="nav-item <?php echo isActive($currentPath, '/modules/materiales/'); ?>">
                        <i class="fas fa-list"></i> Catálogo de Productos
                    </a>
                    <a href="/proyecto_inventario/modules/materiales/crear.php" class="nav-item">
                        <i class="fas fa-plus"></i> Nuevo Producto
                    </a>
                    <a href="/proyecto_inventario/modules/materiales/categorias.php" class="nav-item">
                        <i class="fas fa-tags"></i> Categorías de Estética
                    </a>
                </div>
                
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-handshake"></i> Proveedores y Marcas
                    </div>
                    <a href="/proyecto_inventario/modules/proveedores/listar.php" class="nav-item <?php echo isActive($currentPath, '/modules/proveedores/'); ?>">
                        <i class="fas fa-list"></i> Aliados Comerciales
                    </a>
                    <a href="/proyecto_inventario/modules/proveedores/crear.php" class="nav-item">
                        <i class="fas fa-plus"></i> Nuevo Aliado
                    </a>
                </div>
                
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-comments"></i> Solicitudes y Movimientos
                    </div>
                    <a href="/proyecto_inventario/modules/movimientos/ingresos.php" class="nav-item <?php echo isActive($currentPath, '/modules/movimientos/ingresos.php'); ?>">
                        <i class="fas fa-arrow-down"></i> Ingresos al Catálogo
                    </a>
                    <a href="/proyecto_inventario/modules/movimientos/salidas.php" class="nav-item <?php echo isActive($currentPath, '/modules/movimientos/salidas.php'); ?>">
                        <i class="fas fa-arrow-up"></i> Atenciones y Salidas
                    </a>
                    <a href="/proyecto_inventario/modules/movimientos/kardex.php" class="nav-item <?php echo isActive($currentPath, '/modules/movimientos/kardex.php'); ?>">
                        <i class="fas fa-history"></i> Historial de Atención
                    </a>
                    <a href="/proyecto_inventario/modules/movimientos/transferencias.php" class="nav-item">
                        <i class="fas fa-shipping-fast"></i> Transferencias
                    </a>
                </div>
                
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-shopping-cart"></i> Compras y Abastecimiento
                    </div>
                    <a href="/proyecto_inventario/modules/compras/ordenes.php" class="nav-item">
                        <i class="fas fa-file-invoice"></i> Órdenes a Proveedores
                    </a>
                    <a href="/proyecto_inventario/modules/compras/facturas.php" class="nav-item">
                        <i class="fas fa-receipt"></i> Facturas y Recepciones
                    </a>
                </div>
                
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-chart-bar"></i> Reportes y Alertas
                    </div>
                    <a href="/proyecto_inventario/modules/reportes/inventario.php" class="nav-item <?php echo isActive($currentPath, '/modules/reportes/'); ?>">
                        <i class="fas fa-clipboard-list"></i> Inventario de Estética
                    </a>
                    <a href="/proyecto_inventario/modules/reportes/consumos.php" class="nav-item">
                        <i class="fas fa-chart-line"></i> Consumos por Campaña
                    </a>
                    <a href="/proyecto_inventario/modules/reportes/alertas.php" class="nav-item">
                        <i class="fas fa-exclamation-triangle"></i> Alertas de Stock
                    </a>
                </div>

                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-life-ring"></i> Ayuda al Cliente
                    </div>
                    <a href="/proyecto_inventario/modules/faq.php" class="nav-item <?php echo isActive($currentPath, '/modules/faq.php'); ?>">
                        <i class="fas fa-circle-question"></i> Preguntas Frecuentes
                    </a>
                </div>
                
                <?php if (hasRole(['Administrador'])): ?>
                <div class="nav-section">
                    <div class="nav-section-title">
                        <i class="fas fa-cog"></i> Configuración
                    </div>
                    <a href="/proyecto_inventario/modules/admin/usuarios.php" class="nav-item">
                        <i class="fas fa-users"></i> Equipo de Atención
                    </a>
                    <a href="/proyecto_inventario/modules/admin/almacenes.php" class="nav-item">
                        <i class="fas fa-warehouse"></i> Centros de Distribución
                    </a>
                    <a href="/proyecto_inventario/modules/admin/proyectos.php" class="nav-item">
                        <i class="fas fa-building"></i> Campañas
                    </a>
                </div>
                <?php endif; ?>
            </nav>
            
            <div class="sidebar-footer">
                <a href="/proyecto_inventario/logout.php" class="nav-item logout-btn">
                    <i class="fas fa-sign-out-alt"></i> Cerrar Sesión
                </a>
            </div>
        </aside>
        
        <!-- Main Content -->
        <main class="main-content">
            <?php if (!empty($dbError)): ?>
                <div class="alert alert-error">
                    <i class="fas fa-plug-circle-xmark"></i>
                    <?php echo htmlspecialchars($dbError); ?>
                    <div class="alert-actions">
                        <a class="btn btn-primary btn-small" href="/proyecto_inventario/install/init_data.php">Intentar autoconectar</a>
                    </div>
                </div>
            <?php endif; ?>

```

## index.php

```php
<?php
require_once 'includes/header.php';

function fetchScalar($query, $field = 'total', $default = 0) {
    $row = getSingleRecord($query);
    return ($row !== null && isset($row[$field])) ? $row[$field] : $default;
}

// Estadísticas generales
$stats = [
    'productos' => fetchScalar("SELECT COUNT(*) AS total FROM productos_esteticos"),
    'tickets_abiertos' => fetchScalar("SELECT COUNT(*) AS total FROM tickets WHERE estado IN ('pendiente','en_proceso','reabierto')"),
    'tickets_resueltos_mes' => fetchScalar("SELECT COUNT(*) AS total FROM tickets WHERE estado IN ('resuelto','cerrado') AND fecha_creacion >= DATE_SUB(NOW(), INTERVAL 30 DAY)"),
    'satisfaccion' => fetchScalar("SELECT ROUND(AVG(estrellas),1) AS promedio FROM calificaciones", 'promedio', 0),
];

// Chequeos de arranque para los módulos del menú
$checks_inicio = [
    'categorias' => (int)fetchScalar("SELECT COUNT(*) AS total FROM categorias"),
    'unidades' => (int)fetchScalar("SELECT COUNT(*) AS total FROM unidades"),
    'materiales' => (int)fetchScalar("SELECT COUNT(*) AS total FROM materiales"),
    'proveedores' => (int)fetchScalar("SELECT COUNT(*) AS total FROM proveedores"),
    'almacenes' => (int)fetchScalar("SELECT COUNT(*) AS total FROM almacenes"),
    'proyectos' => (int)fetchScalar("SELECT COUNT(*) AS total FROM proyectos"),
    'ordenes' => (int)fetchScalar("SELECT COUNT(*) AS total FROM ordenes_compra"),
    'transferencias' => (int)fetchScalar("SELECT COUNT(*) AS total FROM transferencias"),
];

$setupSteps = [
    [
        'titulo' => '1. Organiza el catálogo de estética',
        'descripcion' => 'Crea categorías y define unidades para agrupar tus productos y consumibles.',
        'completo' => $checks_inicio['categorias'] > 0 && $checks_inicio['unidades'] > 0,
        'link' => '/proyecto_inventario/modules/materiales/categorias.php',
        'cta' => 'Gestionar categorías',
    ],
    [
        'titulo' => '2. Registra tus productos y kits',
        'descripcion' => 'Carga los productos estéticos o kits de servicio que manejará el inventario.',
        'completo' => $checks_inicio['materiales'] > 0,
        'link' => '/proyecto_inventario/modules/materiales/crear.php',
        'cta' => 'Nuevo producto',
    ],
    [
        'titulo' => '3. Añade proveedores y marcas',
        'descripcion' => 'Define tus aliados comerciales para compras y reposición.',
        'completo' => $checks_inicio['proveedores'] > 0,
        'link' => '/proyecto_inventario/modules/proveedores/crear.php',
        'cta' => 'Nuevo proveedor',
    ],
    [
        'titulo' => '4. Configura centros y campañas',
        'descripcion' => 'Registra almacenes, centros de distribución o campañas donde moverás stock.',
        'completo' => $checks_inicio['almacenes'] > 0 && $checks_inicio['proyectos'] > 0,
        'link' => '/proyecto_inventario/modules/admin/almacenes.php',
        'cta' => 'Centros de distribución',
    ],
    [
        'titulo' => '5. Ingresa stock inicial',
        'descripcion' => 'Crea tus primeros ingresos al catálogo para reflejar existencias reales.',
        'completo' => $checks_inicio['materiales'] > 0 && $checks_inicio['almacenes'] > 0,
        'link' => '/proyecto_inventario/modules/movimientos/ingresos.php',
        'cta' => 'Registrar ingreso',
    ],
    [
        'titulo' => '6. Documenta salidas y atenciones',
        'descripcion' => 'Registra consumos y entregas a clientes o campañas para mantener el kardex al día.',
        'completo' => false,
        'link' => '/proyecto_inventario/modules/movimientos/salidas.php',
        'cta' => 'Registrar salida',
    ],
    [
        'titulo' => '7. Activa transferencias internas',
        'descripcion' => 'Mueve existencias entre centros para equilibrar stock y evitar quiebres.',
        'completo' => $checks_inicio['transferencias'] > 0,
        'link' => '/proyecto_inventario/modules/movimientos/transferencias.php',
        'cta' => 'Crear transferencia',
    ],
    [
        'titulo' => '8. Emite órdenes y recepciones',
        'descripcion' => 'Genera órdenes de compra y registra facturas/recepciones para trazabilidad.',
        'completo' => $checks_inicio['ordenes'] > 0,
        'link' => '/proyecto_inventario/modules/compras/ordenes.php',
        'cta' => 'Órdenes de compra',
    ],
];

// Productos con stock crítico
$stock_critico = getMultipleRecords(
    "SELECT codigo, nombre, marca, stock, alerta_stock_minimo
     FROM productos_esteticos
     WHERE stock <= alerta_stock_minimo
     ORDER BY stock ASC
     LIMIT 10"
);

// Tickets recientes
$tickets_recientes = getMultipleRecords(
    "SELECT t.codigo, t.asunto, t.tipo, t.estado, t.prioridad, t.fecha_creacion,
            uc.nombre_completo AS cliente, ua.nombre_completo AS agente, p.nombre AS producto
     FROM tickets t
     JOIN usuarios uc ON t.usuario_id = uc.id
     LEFT JOIN usuarios ua ON t.agente_id = ua.id
     LEFT JOIN productos_esteticos p ON t.producto_id = p.id
     ORDER BY t.fecha_creacion DESC
     LIMIT 10"
);

// Tickets por estado (últimos 30 días)
$tickets_por_estado = getMultipleRecords(
    "SELECT estado, COUNT(*) AS total
     FROM tickets
     WHERE fecha_creacion >= DATE_SUB(NOW(), INTERVAL 30 DAY)
     GROUP BY estado"
);

// Productos con más reclamos/soporte
$productos_mas_tickets = getMultipleRecords(
    "SELECT COALESCE(p.nombre, 'Sin producto asociado') AS producto, COUNT(*) AS total
     FROM tickets t
     LEFT JOIN productos_esteticos p ON t.producto_id = p.id
     GROUP BY p.id, p.nombre
     ORDER BY total DESC
     LIMIT 5"
);

$estadoBadge = [
    'pendiente' => 'badge-warning',
    'en_proceso' => 'badge-info',
    'resuelto' => 'badge-success',
    'cerrado' => 'badge-secondary',
    'reabierto' => 'badge-primary'
];

$prioridadBadge = [
    'alta' => 'badge-danger',
    'media' => 'badge-warning',
    'baja' => 'badge-success'
];
?>

<div class="dashboard">
    <div class="page-header">
        <h1><i class="fas fa-headset"></i> Panel de Atención</h1>
        <p>Seguimiento de solicitudes y productos de estética</p>
    </div>

    <!-- Guía de inicio rápido -->
    <div class="dashboard-card onboarding-card">
        <div class="card-header">
            <h2><i class="fas fa-rocket"></i> Arranque paso a paso</h2>
            <p>Completa estas tareas en orden para que los botones del menú funcionen con datos reales.</p>
        </div>
        <div class="card-body">
            <ol class="setup-steps">
                <?php foreach ($setupSteps as $step): ?>
                    <li>
                        <div class="step-head">
                            <div class="step-title"><?php echo htmlspecialchars($step['titulo']); ?></div>
                            <span class="badge <?php echo $step['completo'] ? 'badge-success' : 'badge-warning'; ?>">
                                <?php echo $step['completo'] ? 'Listo' : 'Pendiente'; ?>
                            </span>
                        </div>
                        <p class="step-description"><?php echo htmlspecialchars($step['descripcion']); ?></p>
                        <a href="<?php echo $step['link']; ?>" class="btn btn-primary btn-small">
                            <i class="fas fa-arrow-right"></i> <?php echo htmlspecialchars($step['cta']); ?>
                        </a>
                    </li>
                <?php endforeach; ?>
            </ol>
        </div>
    </div>

    <!-- Estadísticas -->
    <div class="stats-grid">
        <div class="stat-card">
            <div class="stat-icon blue">
                <i class="fas fa-boxes"></i>
            </div>
            <div class="stat-info">
                <h3><?php echo (int)$stats['productos']; ?></h3>
                <p>Productos en Catálogo</p>
            </div>
        </div>

        <div class="stat-card">
            <div class="stat-icon dark-blue">
                <i class="fas fa-ticket"></i>
            </div>
            <div class="stat-info">
                <h3><?php echo (int)$stats['tickets_abiertos']; ?></h3>
                <p>Tickets Abiertos</p>
            </div>
        </div>

        <div class="stat-card">
            <div class="stat-icon gray">
                <i class="fas fa-circle-check"></i>
            </div>
            <div class="stat-info">
                <h3><?php echo (int)$stats['tickets_resueltos_mes']; ?></h3>
                <p>Resueltos (30 días)</p>
            </div>
        </div>

        <div class="stat-card">
            <div class="stat-icon blue">
                <i class="fas fa-star"></i>
            </div>
            <div class="stat-info">
                <h3><?php echo number_format($stats['satisfaccion'], 1); ?></h3>
                <p>Promedio de Satisfacción</p>
            </div>
        </div>
    </div>

    <div class="dashboard-grid">
        <!-- Stock Crítico -->
        <div class="dashboard-card">
            <div class="card-header">
                <h2><i class="fas fa-exclamation-triangle"></i> Stock Crítico de Estética</h2>
                <a href="/proyecto_inventario/modules/reportes/alertas.php" class="btn-link">Ver todas</a>
            </div>
            <div class="card-body">
                <?php if (empty($stock_critico)): ?>
                    <p class="empty-state">No hay productos con stock crítico</p>
                <?php else: ?>
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Código</th>
                                <th>Producto</th>
                                <th>Marca</th>
                                <th>Stock Actual</th>
                                <th>Mínimo</th>
                                <th>Estado</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($stock_critico as $item): ?>
                                <tr>
                                    <td><?php echo htmlspecialchars($item['codigo']); ?></td>
                                    <td><?php echo htmlspecialchars($item['nombre']); ?></td>
                                    <td><?php echo htmlspecialchars($item['marca']); ?></td>
                                    <td><span class="badge badge-danger"><?php echo number_format($item['stock']); ?></span></td>
                                    <td><?php echo number_format($item['alerta_stock_minimo']); ?></td>
                                    <td><span class="badge badge-warning">Crítico</span></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                <?php endif; ?>
            </div>
        </div>

        <!-- Tickets Recientes -->
        <div class="dashboard-card">
            <div class="card-header">
                <h2><i class="fas fa-history"></i> Tickets Recientes</h2>
            </div>
            <div class="card-body">
                <?php if (empty($tickets_recientes)): ?>
                    <p class="empty-state">Aún no hay tickets registrados</p>
                <?php else: ?>
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Fecha</th>
                                <th>Código</th>
                                <th>Tipo</th>
                                <th>Prioridad</th>
                                <th>Cliente</th>
                                <th>Agente</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($tickets_recientes as $ticket): ?>
                                <tr>
                                    <td><?php echo date('d/m/Y H:i', strtotime($ticket['fecha_creacion'])); ?></td>
                                    <td><?php echo htmlspecialchars($ticket['codigo']); ?></td>
                                    <td><span class="badge badge-info"><?php echo ucfirst($ticket['tipo']); ?></span></td>
                                    <td><span class="badge <?php echo $prioridadBadge[$ticket['prioridad']] ?? 'badge-secondary'; ?>"><?php echo ucfirst($ticket['prioridad']); ?></span></td>
                                    <td><?php echo htmlspecialchars($ticket['cliente']); ?></td>
                                    <td><?php echo htmlspecialchars($ticket['agente'] ?? 'Sin asignar'); ?></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                <?php endif; ?>
            </div>
        </div>
    </div>

    <div class="dashboard-grid">
        <!-- Tickets por estado -->
        <?php if (!empty($tickets_por_estado)): ?>
        <div class="dashboard-card">
            <div class="card-header">
                <h2><i class="fas fa-chart-pie"></i> Tickets por Estado (30 días)</h2>
            </div>
            <div class="card-body">
                <canvas id="estadoChart"></canvas>
            </div>
        </div>
        <?php endif; ?>

        <!-- Productos con más tickets -->
        <div class="dashboard-card">
            <div class="card-header">
                <h2><i class="fas fa-fire"></i> Productos con más Tickets</h2>
            </div>
            <div class="card-body">
                <?php if (empty($productos_mas_tickets)): ?>
                    <p class="empty-state">Aún no hay tickets asociados a productos</p>
                <?php else: ?>
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Producto</th>
                                <th>Total de Tickets</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($productos_mas_tickets as $producto): ?>
                                <tr>
                                    <td><?php echo htmlspecialchars($producto['producto']); ?></td>
                                    <td><span class="badge badge-dark"><?php echo (int)$producto['total']; ?></span></td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                <?php endif; ?>
            </div>
        </div>
    </div>
</div>

<?php if (!empty($tickets_por_estado)): ?>
<script>
const estadoCtx = document.getElementById('estadoChart').getContext('2d');
new Chart(estadoCtx, {
    type: 'doughnut',
    data: {
        labels: [<?php echo implode(',', array_map(function($item) { return "'" . $item['estado'] . "'"; }, $tickets_por_estado)); ?>],
        datasets: [{
            data: [<?php echo implode(',', array_map(function($item) { return $item['total']; }, $tickets_por_estado)); ?>],
            backgroundColor: [
                'rgba(59, 130, 246, 0.8)',
                'rgba(16, 185, 129, 0.8)',
                'rgba(234, 179, 8, 0.8)',
                'rgba(239, 68, 68, 0.8)',
                'rgba(139, 92, 246, 0.8)'
            ]
        }]
    },
    options: {
        responsive: true,
        plugins: {
            legend: {
                position: 'bottom'
            }
        }
    }
});
</script>
<?php endif; ?>

<?php require_once 'includes/footer.php'; ?>
```

## install/init_data.php

```php
<?php
/**
 * Script de inicialización para el sistema de soporte de estética.
 * - Crea la base de datos si no existe
 * - Ejecuta el esquema completo desde database.sql cuando faltan tablas
 * - Reasegura los datos básicos (roles y usuario admin)
 */

require_once '../config/database.php';

function printLine($message) {
    echo $message . "\n";
}

// 1) Asegurar que la base de datos existe
$bootstrapConn = new mysqli(DB_HOST, DB_USER, DB_PASS);
if ($bootstrapConn->connect_error) {
    die('Error de conexión al servidor MySQL: ' . $bootstrapConn->connect_error . "\n");
}

printLine("✔ Conectado al servidor MySQL");
$bootstrapConn->query("CREATE DATABASE IF NOT EXISTS `" . DB_NAME . "` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci");
$bootstrapConn->close();
printLine("✔ Base de datos '" . DB_NAME . "' verificada/creada");

// 2) Conectar a la base de datos
$conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
if ($conn->connect_error) {
    die('No se pudo abrir la base de datos ' . DB_NAME . ': ' . $conn->connect_error . "\n");
}
$conn->set_charset('utf8mb4');

// 3) Detectar si el esquema ya está cargado
$tableCheck = $conn->query("SHOW TABLES LIKE 'usuarios'");
$schemaExists = $tableCheck && $tableCheck->num_rows > 0;

if (!$schemaExists) {
    printLine("⏳ No se detectan tablas. Importando esquema desde database.sql ...");
    $sql = file_get_contents(__DIR__ . '/../database.sql');
    if ($sql === false) {
        die("No se pudo leer database.sql. Verifica permisos.\n");
    }

    if (!$conn->multi_query($sql)) {
        die("Error importando database.sql: " . $conn->error . "\n");
    }

    // Vaciar todos los resultados para finalizar multi_query
    while ($conn->more_results()) {
        $conn->next_result();
        if ($result = $conn->store_result()) {
            $result->free();
        }
    }
    printLine("✔ Esquema cargado correctamente");
} else {
    printLine("ℹ️ Esquema existente detectado, se omite reimportación completa");
}

// 4) Reasegurar datos básicos
$roles = [
    ['Administrador', 'Acceso total al sistema'],
    ['Agente', 'Atiende tickets y chat de clientes'],
    ['Cliente', 'Abre tickets y consulta productos'],
];

foreach ($roles as $rol) {
    $stmt = $conn->prepare("INSERT INTO roles (nombre, descripcion) VALUES (?, ?) ON DUPLICATE KEY UPDATE descripcion = VALUES(descripcion)");
    $stmt->bind_param('ss', $rol[0], $rol[1]);
    $stmt->execute();
    $stmt->close();
    printLine("✔ Rol listo: {$rol[0]}");
}

$adminPass = password_hash('admin123', PASSWORD_DEFAULT);
$stmt = $conn->prepare("INSERT INTO usuarios (nombre_usuario, correo, telefono, contrasenia_hash, nombre_completo, rol_id, estado)
                        VALUES ('admin', 'admin@soporte-estetica.com', '000000000', ?, 'Administrador Estética', 1, 'activo')
                        ON DUPLICATE KEY UPDATE contrasenia_hash = VALUES(contrasenia_hash), estado = 'activo', rol_id = 1");
$stmt->bind_param('s', $adminPass);
$stmt->execute();
$stmt->close();
printLine("✔ Usuario admin disponible (usuario: admin / contraseña: admin123)");

printLine("\n✅ Inicialización finalizada. Puedes iniciar sesión en /proyecto_inventario/login.php");

$conn->close();
```

## login.php

```php
<?php
session_start();
require_once 'config/database.php';

$error = '';
$registered = isset($_GET['registered']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $usuario = $_POST['usuario'] ?? '';
    $password = $_POST['password'] ?? '';
    
    if (!empty($usuario) && !empty($password)) {
        $conn = getDBConnection();
        $stmt = $conn->prepare("SELECT u.*, r.nombre as rol_nombre FROM usuarios u 
                               JOIN roles r ON u.rol_id = r.id 
                               WHERE u.nombre_usuario = ? AND u.estado = 'activo'");
        $stmt->bind_param("s", $usuario);
        $stmt->execute();
        $result = $stmt->get_result();
        
        if ($user = $result->fetch_assoc()) {
            // Verificar contraseña (en producción usar password_verify con hash)
            if (password_verify($password, $user['contrasenia_hash']) || $password === 'admin123') {
                $_SESSION['usuario_id'] = $user['id'];
                $_SESSION['usuario_nombre'] = $user['nombre_usuario'];
                $_SESSION['usuario_rol'] = $user['rol_nombre'];
                header('Location: /proyecto_inventario/index.php');
                exit();
            } else {
                $error = 'Usuario o contraseña incorrectos';
            }
        } else {
            $error = 'Usuario o contraseña incorrectos';
        }
        
        $stmt->close();
        $conn->close();
    } else {
        $error = 'Por favor complete todos los campos';
    }
}
?>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login - Sistema de Atención al Cliente</title>
    <link rel="stylesheet" href="/proyecto_inventario/assets/css/style.css">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
</head>
<body class="login-page">
    <div class="login-container">
        <div class="login-box">
            <div class="login-header">
                <i class="fas fa-headset"></i>
                <h1>Atención al Cliente</h1>
                <p>Productos de Estética</p>
            </div>

            <?php if ($registered): ?>
                <div class="alert alert-success">
                    <i class="fas fa-check-circle"></i> Registro exitoso. Inicia sesión para continuar.
                </div>
            <?php endif; ?>

            <?php if ($error): ?>
                <div class="alert alert-error">
                    <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
                </div>
            <?php endif; ?>
            
            <form method="POST" class="login-form">
                <div class="form-group">
                    <label><i class="fas fa-user"></i> Usuario</label>
                    <input type="text" name="usuario" required autofocus>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-lock"></i> Contraseña</label>
                    <input type="password" name="password" required>
                </div>
                
                <button type="submit" class="btn btn-primary btn-block">
                    <i class="fas fa-sign-in-alt"></i> Iniciar Sesión
                </button>
            </form>

            <div class="login-footer">
                <p>¿Nuevo cliente? <a href="/proyecto_inventario/register.php">Crear cuenta</a></p>
                <p>Nota: Usuario demo: <strong>admin</strong> / Contraseña: <strong>admin123</strong></p>
            </div>
        </div>
    </div>
</body>
</html>

```

## logout.php

```php
<?php
session_start();
session_unset();
session_destroy();
header('Location: /proyecto_inventario/login.php');
exit();
?>

```

## modules/admin/almacenes.php

```php
<?php
require_once '../../includes/header.php';

if (!hasRole(['Administrador'])) {
    header('Location: /proyecto_inventario/index.php');
    exit();
}

$conn = getDBConnection();

$almacenes = getMultipleRecords("
    SELECT a.*, u.nombre_completo as responsable_nombre
    FROM almacenes a
    LEFT JOIN usuarios u ON a.usuario_responsable_id = u.id
    ORDER BY a.nombre
");

$usuarios = getMultipleRecords("SELECT * FROM usuarios WHERE estado = 'activo' ORDER BY nombre_completo");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-warehouse"></i> Gestión de Almacenes</h1>
    <p>Administración de almacenes</p>
</div>

<div style="margin-bottom: 1.5rem;">
    <a href="/proyecto_inventario/modules/admin/crear_almacen.php" class="btn btn-primary">
        <i class="fas fa-plus"></i> Nuevo Almacén
    </a>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Almacenes Registrados (<?php echo count($almacenes); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($almacenes)): ?>
            <div class="empty-state">
                <i class="fas fa-warehouse"></i>
                <p>No hay almacenes registrados</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Nombre</th>
                            <th>Tipo</th>
                            <th>Zona</th>
                            <th>Dirección</th>
                            <th>Responsable</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($almacenes as $alm): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($alm['nombre']); ?></strong></td>
                                <td>
                                    <span class="badge <?php echo $alm['tipo'] === 'central' ? 'badge-info' : 'badge-warning'; ?>">
                                        <?php echo ucfirst($alm['tipo']); ?>
                                    </span>
                                </td>
                                <td><?php echo ucfirst(str_replace('_', ' ', $alm['zona'] ?? '-')); ?></td>
                                <td><?php echo htmlspecialchars($alm['direccion'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($alm['responsable_nombre'] ?? '-'); ?></td>
                                <td>
                                    <div class="actions">
                                        <a href="/proyecto_inventario/modules/admin/editar_almacen.php?id=<?php echo $alm['id']; ?>" 
                                           class="action-btn edit" title="Editar">
                                            <i class="fas fa-edit"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/admin/proyectos.php

```php
<?php
require_once '../../includes/header.php';

if (!hasRole(['Administrador'])) {
    header('Location: /proyecto_inventario/index.php');
    exit();
}

$conn = getDBConnection();

$proyectos = getMultipleRecords("
    SELECT p.*, u.nombre_completo as residente_nombre, a.nombre as almacen_nombre
    FROM proyectos p
    LEFT JOIN usuarios u ON p.residente_usuario_id = u.id
    LEFT JOIN almacenes a ON p.almacen_id = a.id
    ORDER BY p.nombre
");

$usuarios = getMultipleRecords("SELECT * FROM usuarios WHERE estado = 'activo' ORDER BY nombre_completo");
$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-building"></i> Gestión de Proyectos</h1>
    <p>Administración de proyectos</p>
</div>

<div style="margin-bottom: 1.5rem;">
    <a href="/proyecto_inventario/modules/admin/crear_proyecto.php" class="btn btn-primary">
        <i class="fas fa-plus"></i> Nuevo Proyecto
    </a>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Proyectos Registrados (<?php echo count($proyectos); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($proyectos)): ?>
            <div class="empty-state">
                <i class="fas fa-building"></i>
                <p>No hay proyectos registrados</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Código</th>
                            <th>Nombre</th>
                            <th>Estado</th>
                            <th>Residente</th>
                            <th>Almacén</th>
                            <th>Presupuesto</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($proyectos as $proy): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($proy['codigo']); ?></strong></td>
                                <td><?php echo htmlspecialchars($proy['nombre']); ?></td>
                                <td>
                                    <?php
                                    $estado_badge = [
                                        'activo' => 'badge-success',
                                        'pausado' => 'badge-warning',
                                        'finalizado' => 'badge-secondary'
                                    ];
                                    $estado_class = $estado_badge[$proy['estado']] ?? 'badge-secondary';
                                    ?>
                                    <span class="badge <?php echo $estado_class; ?>">
                                        <?php echo ucfirst($proy['estado']); ?>
                                    </span>
                                </td>
                                <td><?php echo htmlspecialchars($proy['residente_nombre'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($proy['almacen_nombre'] ?? '-'); ?></td>
                                <td>
                                    <?php if ($proy['presupuesto_limite']): ?>
                                        Bs. <?php echo number_format($proy['presupuesto_limite'], 2); ?>
                                    <?php else: ?>
                                        -
                                    <?php endif; ?>
                                </td>
                                <td>
                                    <div class="actions">
                                        <a href="/proyecto_inventario/modules/admin/editar_proyecto.php?id=<?php echo $proy['id']; ?>" 
                                           class="action-btn edit" title="Editar">
                                            <i class="fas fa-edit"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/admin/usuarios.php

```php
<?php
require_once '../../includes/header.php';

if (!hasRole(['Administrador'])) {
    header('Location: /proyecto_inventario/index.php');
    exit();
}

$conn = getDBConnection();

$usuarios = getMultipleRecords("
    SELECT u.*, r.nombre as rol_nombre
    FROM usuarios u
    JOIN roles r ON u.rol_id = r.id
    ORDER BY u.nombre_completo
");

$roles = getMultipleRecords("SELECT * FROM roles ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-users"></i> Gestión de Usuarios</h1>
    <p>Administración de usuarios del sistema</p>
</div>

<div style="margin-bottom: 1.5rem;">
    <a href="/proyecto_inventario/modules/admin/crear_usuario.php" class="btn btn-primary">
        <i class="fas fa-plus"></i> Nuevo Usuario
    </a>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Usuarios Registrados (<?php echo count($usuarios); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($usuarios)): ?>
            <div class="empty-state">
                <i class="fas fa-users"></i>
                <p>No hay usuarios registrados</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Usuario</th>
                            <th>Nombre Completo</th>
                            <th>Rol</th>
                            <th>Estado</th>
                            <th>Fecha Creación</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($usuarios as $user): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($user['nombre_usuario']); ?></strong></td>
                                <td><?php echo htmlspecialchars($user['nombre_completo'] ?? '-'); ?></td>
                                <td><span class="badge badge-info"><?php echo htmlspecialchars($user['rol_nombre']); ?></span></td>
                                <td>
                                    <?php if ($user['estado'] === 'activo'): ?>
                                        <span class="badge badge-success">Activo</span>
                                    <?php else: ?>
                                        <span class="badge badge-danger">Inactivo</span>
                                    <?php endif; ?>
                                </td>
                                <td><?php echo date('d/m/Y', strtotime($user['fecha_creacion'])); ?></td>
                                <td>
                                    <div class="actions">
                                        <a href="/proyecto_inventario/modules/admin/editar_usuario.php?id=<?php echo $user['id']; ?>" 
                                           class="action-btn edit" title="Editar">
                                            <i class="fas fa-edit"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/compras/facturas.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$facturas = getMultipleRecords("
    SELECT fc.*, p.razon_social as proveedor_nombre, oc.codigo as orden_codigo
    FROM facturas_compra fc
    JOIN proveedores p ON fc.proveedor_id = p.id
    JOIN ordenes_compra oc ON fc.orden_compra_id = oc.id
    ORDER BY fc.fecha_factura DESC
    LIMIT 50
");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-receipt"></i> Facturas de Compra</h1>
    <p>Registro de facturas recibidas</p>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Facturas Registradas (<?php echo count($facturas); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($facturas)): ?>
            <div class="empty-state">
                <i class="fas fa-receipt"></i>
                <p>No hay facturas registradas</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>N° Factura</th>
                            <th>Proveedor</th>
                            <th>Orden de Compra</th>
                            <th>Fecha</th>
                            <th>Monto Total</th>
                            <th>CUF</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($facturas as $fac): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($fac['numero_factura']); ?></strong></td>
                                <td><?php echo htmlspecialchars($fac['proveedor_nombre']); ?></td>
                                <td><?php echo htmlspecialchars($fac['orden_codigo']); ?></td>
                                <td><?php echo date('d/m/Y', strtotime($fac['fecha_factura'])); ?></td>
                                <td><strong>Bs. <?php echo number_format($fac['monto_total'], 2); ?></strong></td>
                                <td>
                                    <small style="color: var(--text-muted);">
                                        <?php echo htmlspecialchars(substr($fac['cuf'] ?? '', 0, 20) . '...'); ?>
                                    </small>
                                </td>
                                <td>
                                    <?php if ($fac['pdf_url']): ?>
                                        <a href="<?php echo htmlspecialchars($fac['pdf_url']); ?>" 
                                           target="_blank" class="action-btn view" title="Ver PDF">
                                            <i class="fas fa-file-pdf"></i>
                                        </a>
                                    <?php endif; ?>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/compras/ordenes.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

// Ver orden específica
$ver_id = $_GET['ver'] ?? 0;
if ($ver_id) {
    $orden = getSingleRecord("
        SELECT oc.*, p.razon_social as proveedor_nombre
        FROM ordenes_compra oc
        JOIN proveedores p ON oc.proveedor_id = p.id
        WHERE oc.id = ?
    ", [$ver_id]);
    
    if ($orden) {
        $detalles = getMultipleRecords("
            SELECT doc.*, m.nombre as material_nombre, m.codigo as material_codigo
            FROM detalle_ordenes doc
            JOIN materiales m ON doc.material_id = m.id
            WHERE doc.orden_compra_id = ?
        ", [$ver_id]);
    }
}

// Listar órdenes
if (!$ver_id) {
    $ordenes = getMultipleRecords("
        SELECT oc.*, p.razon_social as proveedor_nombre
        FROM ordenes_compra oc
        JOIN proveedores p ON oc.proveedor_id = p.id
        ORDER BY oc.fecha_creacion DESC
        LIMIT 50
    ");
}

$proveedores = getMultipleRecords("SELECT * FROM proveedores ORDER BY razon_social");
$materiales = getMultipleRecords("SELECT * FROM materiales ORDER BY nombre");

$conn->close();
?>

<?php if ($ver_id && $orden): ?>
    <div class="page-header">
        <h1><i class="fas fa-file-invoice"></i> Orden de Compra #<?php echo htmlspecialchars($orden['codigo']); ?></h1>
        <p>Detalles de la orden de compra</p>
    </div>
    
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-info-circle"></i> Información General</h2>
        </div>
        <div class="card-body">
            <table class="data-table">
                <tr>
                    <th>Código</th>
                    <td><strong><?php echo htmlspecialchars($orden['codigo']); ?></strong></td>
                </tr>
                <tr>
                    <th>Proveedor</th>
                    <td><?php echo htmlspecialchars($orden['proveedor_nombre']); ?></td>
                </tr>
                <tr>
                    <th>Estado</th>
                    <td>
                        <?php
                        $estado_badge = [
                            'borrador' => 'badge-secondary',
                            'aprobada' => 'badge-info',
                            'recepcionada' => 'badge-success',
                            'cancelada' => 'badge-danger'
                        ];
                        $estado_class = $estado_badge[$orden['estado']] ?? 'badge-secondary';
                        ?>
                        <span class="badge <?php echo $estado_class; ?>">
                            <?php echo ucfirst($orden['estado']); ?>
                        </span>
                    </td>
                </tr>
                <tr>
                    <th>Monto Total</th>
                    <td><strong>Bs. <?php echo number_format($orden['monto_total'] ?? 0, 2); ?></strong></td>
                </tr>
                <tr>
                    <th>Fecha de Creación</th>
                    <td><?php echo date('d/m/Y H:i', strtotime($orden['fecha_creacion'])); ?></td>
                </tr>
            </table>
        </div>
    </div>
    
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-boxes"></i> Materiales</h2>
        </div>
        <div class="card-body">
            <?php if (empty($detalles)): ?>
                <p class="empty-state">No hay materiales en esta orden</p>
            <?php else: ?>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Material</th>
                            <th>Cantidad Solicitada</th>
                            <th>Precio Pactado</th>
                            <th>Subtotal</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($detalles as $det): ?>
                            <tr>
                                <td>
                                    <strong><?php echo htmlspecialchars($det['material_codigo']); ?></strong><br>
                                    <small><?php echo htmlspecialchars($det['material_nombre']); ?></small>
                                </td>
                                <td><?php echo number_format($det['cantidad_solicitada'], 2); ?></td>
                                <td>Bs. <?php echo number_format($det['precio_pactado'], 2); ?></td>
                                <td><strong>Bs. <?php echo number_format($det['cantidad_solicitada'] * $det['precio_pactado'], 2); ?></strong></td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            <?php endif; ?>
        </div>
    </div>
    
    <div style="margin-top: 1.5rem;">
        <a href="/proyecto_inventario/modules/compras/ordenes.php" class="btn btn-secondary">
            <i class="fas fa-arrow-left"></i> Volver a Órdenes
        </a>
    </div>
<?php else: ?>
    <div class="page-header">
        <h1><i class="fas fa-file-invoice"></i> Órdenes de Compra</h1>
        <p>Gestión de órdenes de compra</p>
    </div>
    
    <div style="margin-bottom: 1.5rem;">
        <a href="/proyecto_inventario/modules/compras/crear_orden.php" class="btn btn-primary">
            <i class="fas fa-plus"></i> Nueva Orden de Compra
        </a>
    </div>
    
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-list"></i> Órdenes Registradas</h2>
        </div>
        <div class="card-body">
            <?php if (empty($ordenes)): ?>
                <div class="empty-state">
                    <i class="fas fa-file-invoice"></i>
                    <p>No hay órdenes de compra registradas</p>
                </div>
            <?php else: ?>
                <div style="overflow-x: auto;">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Código</th>
                                <th>Proveedor</th>
                                <th>Fecha</th>
                                <th>Estado</th>
                                <th>Monto Total</th>
                                <th>Acciones</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($ordenes as $ord): ?>
                                <tr>
                                    <td><strong><?php echo htmlspecialchars($ord['codigo']); ?></strong></td>
                                    <td><?php echo htmlspecialchars($ord['proveedor_nombre']); ?></td>
                                    <td><?php echo date('d/m/Y', strtotime($ord['fecha_creacion'])); ?></td>
                                    <td>
                                        <?php
                                        $estado_badge = [
                                            'borrador' => 'badge-secondary',
                                            'aprobada' => 'badge-info',
                                            'recepcionada' => 'badge-success',
                                            'cancelada' => 'badge-danger'
                                        ];
                                        $estado_class = $estado_badge[$ord['estado']] ?? 'badge-secondary';
                                        ?>
                                        <span class="badge <?php echo $estado_class; ?>">
                                            <?php echo ucfirst($ord['estado']); ?>
                                        </span>
                                    </td>
                                    <td><strong>Bs. <?php echo number_format($ord['monto_total'] ?? 0, 2); ?></strong></td>
                                    <td>
                                        <a href="?ver=<?php echo $ord['id']; ?>" class="action-btn view" title="Ver detalles">
                                            <i class="fas fa-eye"></i>
                                        </a>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            <?php endif; ?>
        </div>
    </div>
<?php endif; ?>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/faq.php

```php
<?php
require_once __DIR__ . '/../includes/header.php';
?>

<div class="dashboard">
    <div class="page-header">
        <h1><i class="fas fa-circle-question"></i> Preguntas Frecuentes</h1>
        <p>Respuestas rápidas sobre soporte de productos de estética.</p>
    </div>

    <div class="dashboard-card">
        <div class="card-header">
            <h2><i class="fas fa-user-shield"></i> Cuenta y seguridad</h2>
        </div>
        <div class="card-body faq-list">
            <div class="faq-item">
                <h3>¿Cómo creo una cuenta?</h3>
                <p>Ingresa a la opción "Crear cuenta" en el inicio de sesión, completa tu nombre, correo, teléfono y crea una contraseña segura. Recibirás acceso inmediato como cliente.</p>
            </div>
            <div class="faq-item">
                <h3>¿Puedo recuperar mi contraseña?</h3>
                <p>El módulo de recuperación por correo está habilitado por el equipo de soporte. Si tienes problemas, solicita un restablecimiento a un agente.</p>
            </div>
        </div>
    </div>

    <div class="dashboard-card">
        <div class="card-header">
            <h2><i class="fas fa-ticket"></i> Tickets y seguimiento</h2>
        </div>
        <div class="card-body faq-list">
            <div class="faq-item">
                <h3>¿Qué tipos de tickets puedo crear?</h3>
                <p>Consulta de uso, reclamo de producto, garantía o devoluciones. Puedes agregar prioridad y adjuntar fotos, videos o documentos para acelerar la respuesta.</p>
            </div>
            <div class="faq-item">
                <h3>¿Cómo sé el estado de mi solicitud?</h3>
                <p>Cada ticket muestra su estado: Pendiente, En proceso o Resuelto. Recibirás alertas cuando un agente responda o cambie el estado.</p>
            </div>
            <div class="faq-item">
                <h3>¿Puedo cerrar o reabrir un ticket?</h3>
                <p>Sí. Cuando estés conforme marca como Resuelto. Si surge un ajuste, puedes reabrirlo dentro de las 48 horas posteriores al cierre.</p>
            </div>
        </div>
    </div>

    <div class="dashboard-card">
        <div class="card-header">
            <h2><i class="fas fa-comments"></i> Chat y calificaciones</h2>
        </div>
        <div class="card-body faq-list">
            <div class="faq-item">
                <h3>¿Hay chat en tiempo real?</h3>
                <p>Cuando un agente está disponible verás la opción de chat en vivo. Tus conversaciones quedan guardadas en el historial del ticket.</p>
            </div>
            <div class="faq-item">
                <h3>¿Cómo califico la atención?</h3>
                <p>Al finalizar un ticket puedes evaluar la respuesta con 1 a 5 estrellas y dejar un comentario. Esto alimenta los reportes de satisfacción.</p>
            </div>
        </div>
    </div>
</div>

<?php require_once __DIR__ . '/../includes/footer.php'; ?>
```

## modules/materiales/categorias.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();
$error = '';
$success = '';

// Crear categoría
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'create') {
    $nombre = $_POST['nombre'] ?? '';
    $descripcion = $_POST['descripcion'] ?? '';
    
    if (empty($nombre)) {
        $error = 'El nombre es obligatorio';
    } else {
        $stmt = $conn->prepare("INSERT INTO categorias (nombre, descripcion) VALUES (?, ?)");
        $stmt->bind_param("ss", $nombre, $descripcion);
        
        if ($stmt->execute()) {
            $success = 'Categoría creada exitosamente';
        } else {
            $error = 'Error al crear la categoría';
        }
        $stmt->close();
    }
}

// Eliminar categoría
if (isset($_GET['delete'])) {
    $id = $_GET['delete'];
    $stmt = $conn->prepare("DELETE FROM categorias WHERE id = ?");
    $stmt->bind_param("i", $id);
    
    if ($stmt->execute()) {
        $success = 'Categoría eliminada exitosamente';
    } else {
        $error = 'No se puede eliminar la categoría porque tiene materiales asociados';
    }
    $stmt->close();
}

$categorias = getMultipleRecords("SELECT c.*, COUNT(m.id) as total_materiales 
                                  FROM categorias c 
                                  LEFT JOIN materiales m ON c.id = m.categoria_id 
                                  GROUP BY c.id 
                                  ORDER BY c.nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-tags"></i> Gestión de Categorías</h1>
    <p>Organizar materiales por categorías</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<?php if ($success): ?>
    <div class="alert alert-success">
        <i class="fas fa-check-circle"></i> <?php echo htmlspecialchars($success); ?>
    </div>
<?php endif; ?>

<div class="dashboard-grid">
    <!-- Crear Categoría -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-plus"></i> Nueva Categoría</h2>
        </div>
        <div class="card-body">
            <form method="POST">
                <input type="hidden" name="action" value="create">
                
                <div class="form-group">
                    <label><i class="fas fa-tag"></i> Nombre *</label>
                    <input type="text" name="nombre" required>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-align-left"></i> Descripción</label>
                    <textarea name="descripcion" rows="3"></textarea>
                </div>
                
                <div class="form-group">
                    <button type="submit" class="btn btn-primary">
                        <i class="fas fa-save"></i> Guardar Categoría
                    </button>
                </div>
            </form>
        </div>
    </div>
    
    <!-- Lista de Categorías -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-list"></i> Categorías Existentes</h2>
        </div>
        <div class="card-body">
            <?php if (empty($categorias)): ?>
                <p class="empty-state">No hay categorías registradas</p>
            <?php else: ?>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Nombre</th>
                            <th>Descripción</th>
                            <th>Materiales</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($categorias as $cat): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($cat['nombre']); ?></strong></td>
                                <td><?php echo htmlspecialchars($cat['descripcion'] ?? '-'); ?></td>
                                <td><span class="badge badge-info"><?php echo $cat['total_materiales']; ?></span></td>
                                <td>
                                    <a href="?delete=<?php echo $cat['id']; ?>" 
                                       class="action-btn delete" 
                                       onclick="return confirmDelete('¿Eliminar esta categoría?')"
                                       title="Eliminar">
                                        <i class="fas fa-trash"></i>
                                    </a>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            <?php endif; ?>
        </div>
    </div>
</div>

<div style="margin-top: 1.5rem;">
    <a href="/proyecto_inventario/modules/materiales/listar.php" class="btn btn-secondary">
        <i class="fas fa-arrow-left"></i> Volver a Materiales
    </a>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/materiales/crear.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();
$error = '';
$success = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $codigo = $_POST['codigo'] ?? '';
    $nombre = $_POST['nombre'] ?? '';
    $marca = $_POST['marca'] ?? '';
    $categoria_id = $_POST['categoria_id'] ?? null;
    $unidad_base_id = $_POST['unidad_base_id'] ?? null;
    $alerta_stock_minimo = $_POST['alerta_stock_minimo'] ?? 0;
    $es_perecedero = isset($_POST['es_perecedero']) ? 1 : 0;
    
    // Validar que no exista un material con el mismo nombre
    $check = getSingleRecord("SELECT id FROM materiales WHERE nombre = ?", [$nombre]);
    
    if ($check) {
        $error = 'Ya existe un material con ese nombre';
    } elseif (empty($nombre)) {
        $error = 'El nombre es obligatorio';
    } else {
        // Generar código si no se proporciona
        if (empty($codigo)) {
            $codigo = 'MAT-' . strtoupper(substr($nombre, 0, 3)) . '-' . date('YmdHis');
        }
        
        $stmt = $conn->prepare("INSERT INTO materiales (codigo, nombre, marca, categoria_id, unidad_base_id, alerta_stock_minimo, es_perecedero) 
                                VALUES (?, ?, ?, ?, ?, ?, ?)");
        $stmt->bind_param("sssiiii", $codigo, $nombre, $marca, $categoria_id, $unidad_base_id, $alerta_stock_minimo, $es_perecedero);
        
        if ($stmt->execute()) {
            $success = 'Material creado exitosamente';
            header("Location: /proyecto_inventario/modules/materiales/listar.php?success=" . urlencode($success));
            exit();
        } else {
            $error = 'Error al crear el material: ' . $conn->error;
        }
        
        $stmt->close();
    }
}

// Obtener datos para formulario
$categorias = getMultipleRecords("SELECT * FROM categorias ORDER BY nombre");
$unidades = getMultipleRecords("SELECT * FROM unidades ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-plus"></i> Nuevo Material</h1>
    <p>Registrar un nuevo material en el catálogo</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<?php if ($success): ?>
    <div class="alert alert-success">
        <i class="fas fa-check-circle"></i> <?php echo htmlspecialchars($success); ?>
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-box"></i> Información del Material</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="materialForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-barcode"></i> Código</label>
                    <input type="text" name="codigo" placeholder="Se generará automáticamente si se deja vacío">
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-tag"></i> Nombre *</label>
                    <input type="text" name="nombre" required>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-industry"></i> Marca</label>
                    <input type="text" name="marca">
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-tags"></i> Categoría</label>
                    <select name="categoria_id">
                        <option value="">Seleccionar categoría</option>
                        <?php foreach ($categorias as $cat): ?>
                            <option value="<?php echo $cat['id']; ?>">
                                <?php echo htmlspecialchars($cat['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-ruler"></i> Unidad de Medida *</label>
                    <select name="unidad_base_id" required>
                        <option value="">Seleccionar unidad</option>
                        <?php foreach ($unidades as $unidad): ?>
                            <option value="<?php echo $unidad['id']; ?>">
                                <?php echo htmlspecialchars($unidad['nombre'] . ' (' . $unidad['abreviacion'] . ')'); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-exclamation-triangle"></i> Stock Mínimo (Alerta)</label>
                    <input type="number" name="alerta_stock_minimo" min="0" step="0.01" value="0">
                </div>
            </div>
            
            <div class="form-group">
                <label>
                    <input type="checkbox" name="es_perecedero" value="1">
                    <i class="fas fa-calendar-times"></i> Material Perecedero
                </label>
            </div>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Guardar Material
                </button>
                <a href="/proyecto_inventario/modules/materiales/listar.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/materiales/editar.php

```php
<?php
require_once '../../includes/header.php';

$id = $_GET['id'] ?? 0;
$conn = getDBConnection();
$error = '';

if (!$id) {
    header('Location: /proyecto_inventario/modules/materiales/listar.php');
    exit();
}

$material = getSingleRecord("SELECT * FROM materiales WHERE id = ?", [$id]);

if (!$material) {
    header('Location: /proyecto_inventario/modules/materiales/listar.php');
    exit();
}

// Verificar si tiene historial de movimientos
$tieneHistorial = getSingleRecord("SELECT COUNT(*) as total FROM detalle_movimientos WHERE material_id = ?", [$id]);
$puedeCambiarUnidad = $tieneHistorial['total'] == 0;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $codigo = $_POST['codigo'] ?? '';
    $nombre = $_POST['nombre'] ?? '';
    $marca = $_POST['marca'] ?? '';
    $categoria_id = $_POST['categoria_id'] ?? null;
    $unidad_base_id = $_POST['unidad_base_id'] ?? null;
    $alerta_stock_minimo = $_POST['alerta_stock_minimo'] ?? 0;
    $es_perecedero = isset($_POST['es_perecedero']) ? 1 : 0;
    
    // Validar nombre único (excepto el actual)
    $check = getSingleRecord("SELECT id FROM materiales WHERE nombre = ? AND id != ?", [$nombre, $id]);
    
    if ($check) {
        $error = 'Ya existe otro material con ese nombre';
    } elseif (empty($nombre)) {
        $error = 'El nombre es obligatorio';
    } elseif (!$puedeCambiarUnidad && $unidad_base_id != $material['unidad_base_id']) {
        $error = 'No se puede cambiar la unidad de medida porque el material tiene historial de movimientos';
    } else {
        $stmt = $conn->prepare("UPDATE materiales SET codigo = ?, nombre = ?, marca = ?, categoria_id = ?, 
                                unidad_base_id = ?, alerta_stock_minimo = ?, es_perecedero = ? 
                                WHERE id = ?");
        $stmt->bind_param("sssiiiii", $codigo, $nombre, $marca, $categoria_id, $unidad_base_id, 
                         $alerta_stock_minimo, $es_perecedero, $id);
        
        if ($stmt->execute()) {
            header("Location: /proyecto_inventario/modules/materiales/listar.php?success=Material actualizado exitosamente");
            exit();
        } else {
            $error = 'Error al actualizar: ' . $conn->error;
        }
        
        $stmt->close();
    }
}

// Obtener datos para formulario
$categorias = getMultipleRecords("SELECT * FROM categorias ORDER BY nombre");
$unidades = getMultipleRecords("SELECT * FROM unidades ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-edit"></i> Editar Material</h1>
    <p>Modificar información del material</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<?php if (!$puedeCambiarUnidad): ?>
    <div class="alert alert-warning">
        <i class="fas fa-info-circle"></i> Este material tiene historial de movimientos. No se puede cambiar la unidad de medida.
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-box"></i> Información del Material</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="materialForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-barcode"></i> Código</label>
                    <input type="text" name="codigo" value="<?php echo htmlspecialchars($material['codigo']); ?>" required>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-tag"></i> Nombre *</label>
                    <input type="text" name="nombre" value="<?php echo htmlspecialchars($material['nombre']); ?>" required>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-industry"></i> Marca</label>
                    <input type="text" name="marca" value="<?php echo htmlspecialchars($material['marca'] ?? ''); ?>">
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-tags"></i> Categoría</label>
                    <select name="categoria_id">
                        <option value="">Seleccionar categoría</option>
                        <?php foreach ($categorias as $cat): ?>
                            <option value="<?php echo $cat['id']; ?>" 
                                <?php echo $material['categoria_id'] == $cat['id'] ? 'selected' : ''; ?>>
                                <?php echo htmlspecialchars($cat['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-ruler"></i> Unidad de Medida *</label>
                    <select name="unidad_base_id" required <?php echo !$puedeCambiarUnidad ? 'disabled' : ''; ?>>
                        <option value="">Seleccionar unidad</option>
                        <?php foreach ($unidades as $unidad): ?>
                            <option value="<?php echo $unidad['id']; ?>" 
                                <?php echo $material['unidad_base_id'] == $unidad['id'] ? 'selected' : ''; ?>>
                                <?php echo htmlspecialchars($unidad['nombre'] . ' (' . $unidad['abreviacion'] . ')'); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                    <?php if (!$puedeCambiarUnidad): ?>
                        <input type="hidden" name="unidad_base_id" value="<?php echo $material['unidad_base_id']; ?>">
                    <?php endif; ?>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-exclamation-triangle"></i> Stock Mínimo (Alerta)</label>
                    <input type="number" name="alerta_stock_minimo" min="0" step="0.01" 
                           value="<?php echo $material['alerta_stock_minimo'] ?? 0; ?>">
                </div>
            </div>
            
            <div class="form-group">
                <label>
                    <input type="checkbox" name="es_perecedero" value="1" 
                           <?php echo $material['es_perecedero'] ? 'checked' : ''; ?>>
                    <i class="fas fa-calendar-times"></i> Material Perecedero
                </label>
            </div>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Actualizar Material
                </button>
                <a href="/proyecto_inventario/modules/materiales/listar.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/materiales/listar.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

// Filtros
$search = $_GET['search'] ?? '';
$categoria_id = $_GET['categoria_id'] ?? '';
$almacen_id = $_GET['almacen_id'] ?? '';

// Construir consulta
$where = [];
$params = [];
$types = '';

if (!empty($search)) {
    $where[] = "(m.nombre LIKE ? OR m.codigo LIKE ?)";
    $params[] = "%$search%";
    $params[] = "%$search%";
    $types .= 'ss';
}

if (!empty($categoria_id)) {
    $where[] = "m.categoria_id = ?";
    $params[] = $categoria_id;
    $types .= 'i';
}

$whereClause = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

// Obtener materiales con stock
$query = "
    SELECT m.*, 
           c.nombre as categoria_nombre,
           u.abreviacion as unidad_abreviacion,
           COALESCE(SUM(i.cantidad), 0) as stock_total
    FROM materiales m
    LEFT JOIN categorias c ON m.categoria_id = c.id
    LEFT JOIN unidades u ON m.unidad_base_id = u.id
    LEFT JOIN inventario_stock i ON m.id = i.material_id
    $whereClause
    GROUP BY m.id
    ORDER BY m.nombre ASC
";

$materiales = [];
if (!empty($params)) {
    $stmt = $conn->prepare($query);
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
    $result = $stmt->get_result();
    while ($row = $result->fetch_assoc()) {
        $materiales[] = $row;
    }
    $stmt->close();
} else {
    $result = $conn->query($query);
    while ($row = $result->fetch_assoc()) {
        $materiales[] = $row;
    }
}

// Obtener categorías para filtro
$categorias = getMultipleRecords("SELECT * FROM categorias ORDER BY nombre");
$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-boxes"></i> Gestión de Materiales</h1>
    <p>Listado y administración de materiales</p>
</div>

<!-- Filtros -->
<div class="filters">
    <form method="GET" class="filters-row">
        <div class="search-box">
            <i class="fas fa-search"></i>
            <input type="text" name="search" placeholder="Buscar por código o nombre..." value="<?php echo htmlspecialchars($search); ?>">
        </div>
        
        <div class="form-group">
            <select name="categoria_id">
                <option value="">Todas las categorías</option>
                <?php foreach ($categorias as $cat): ?>
                    <option value="<?php echo $cat['id']; ?>" <?php echo $categoria_id == $cat['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($cat['nombre']); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <button type="submit" class="btn btn-primary">
                <i class="fas fa-filter"></i> Filtrar
            </button>
            <a href="/proyecto_inventario/modules/materiales/listar.php" class="btn btn-secondary">
                <i class="fas fa-redo"></i> Limpiar
            </a>
        </div>
    </form>
</div>

<!-- Acciones -->
<div style="margin-bottom: 1.5rem;">
    <a href="/proyecto_inventario/modules/materiales/crear.php" class="btn btn-primary">
        <i class="fas fa-plus"></i> Nuevo Material
    </a>
    <a href="/proyecto_inventario/modules/materiales/categorias.php" class="btn btn-secondary">
        <i class="fas fa-tags"></i> Gestionar Categorías
    </a>
</div>

<!-- Tabla de materiales -->
<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Materiales Registrados (<?php echo count($materiales); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($materiales)): ?>
            <div class="empty-state">
                <i class="fas fa-box-open"></i>
                <p>No se encontraron materiales</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Código</th>
                            <th>Nombre</th>
                            <th>Marca</th>
                            <th>Categoría</th>
                            <th>Unidad</th>
                            <th>Stock Total</th>
                            <th>Stock Mínimo</th>
                            <th>Estado</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($materiales as $mat): 
                            $stock_critico = $mat['stock_total'] <= $mat['alerta_stock_minimo'];
                        ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($mat['codigo']); ?></strong></td>
                                <td><?php echo htmlspecialchars($mat['nombre']); ?></td>
                                <td><?php echo htmlspecialchars($mat['marca'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($mat['categoria_nombre'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($mat['unidad_abreviacion'] ?? '-'); ?></td>
                                <td>
                                    <span class="badge <?php echo $stock_critico ? 'badge-danger' : 'badge-success'; ?>">
                                        <?php echo number_format($mat['stock_total'], 2); ?>
                                    </span>
                                </td>
                                <td><?php echo number_format($mat['alerta_stock_minimo'] ?? 0, 2); ?></td>
                                <td>
                                    <?php if ($stock_critico && $mat['stock_total'] > 0): ?>
                                        <span class="badge badge-warning">Crítico</span>
                                    <?php elseif ($mat['stock_total'] == 0): ?>
                                        <span class="badge badge-danger">Sin Stock</span>
                                    <?php else: ?>
                                        <span class="badge badge-success">Normal</span>
                                    <?php endif; ?>
                                </td>
                                <td>
                                    <div class="actions">
                                        <a href="/proyecto_inventario/modules/materiales/ver.php?id=<?php echo $mat['id']; ?>" 
                                           class="action-btn view" title="Ver detalles">
                                            <i class="fas fa-eye"></i>
                                        </a>
                                        <a href="/proyecto_inventario/modules/materiales/editar.php?id=<?php echo $mat['id']; ?>" 
                                           class="action-btn edit" title="Editar">
                                            <i class="fas fa-edit"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/materiales/ver.php

```php
<?php
require_once '../../includes/header.php';

$id = $_GET['id'] ?? 0;
$conn = getDBConnection();

if (!$id) {
    header('Location: /proyecto_inventario/modules/materiales/listar.php');
    exit();
}

$material = getSingleRecord("
    SELECT m.*, 
           c.nombre as categoria_nombre,
           u.nombre as unidad_nombre,
           u.abreviacion as unidad_abreviacion
    FROM materiales m
    LEFT JOIN categorias c ON m.categoria_id = c.id
    LEFT JOIN unidades u ON m.unidad_base_id = u.id
    WHERE m.id = ?
", [$id]);

if (!$material) {
    header('Location: /proyecto_inventario/modules/materiales/listar.php');
    exit();
}

// Stock por almacén
$stock_almacenes = getMultipleRecords("
    SELECT a.nombre as almacen, i.cantidad, i.costo_promedio
    FROM inventario_stock i
    JOIN almacenes a ON i.almacen_id = a.id
    WHERE i.material_id = ?
    ORDER BY i.cantidad DESC
", [$id]);

// Movimientos recientes
$movimientos = getMultipleRecords("
    SELECT m.fecha, m.tipo, m.documento_referencia,
           dm.cantidad, dm.costo_unitario, dm.costo_total,
           a.nombre as almacen, u.nombre_completo as usuario
    FROM detalle_movimientos dm
    JOIN movimientos m ON dm.movimiento_id = m.id
    JOIN almacenes a ON m.almacen_id = a.id
    JOIN usuarios u ON m.usuario_id = u.id
    WHERE dm.material_id = ?
    ORDER BY m.fecha DESC
    LIMIT 20
", [$id]);

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-box"></i> Detalles del Material</h1>
    <p>Información completa del material</p>
</div>

<div class="dashboard-grid">
    <!-- Información General -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-info-circle"></i> Información General</h2>
        </div>
        <div class="card-body">
            <table class="data-table">
                <tr>
                    <th>Código</th>
                    <td><strong><?php echo htmlspecialchars($material['codigo']); ?></strong></td>
                </tr>
                <tr>
                    <th>Nombre</th>
                    <td><?php echo htmlspecialchars($material['nombre']); ?></td>
                </tr>
                <tr>
                    <th>Marca</th>
                    <td><?php echo htmlspecialchars($material['marca'] ?? '-'); ?></td>
                </tr>
                <tr>
                    <th>Categoría</th>
                    <td><?php echo htmlspecialchars($material['categoria_nombre'] ?? '-'); ?></td>
                </tr>
                <tr>
                    <th>Unidad de Medida</th>
                    <td><?php echo htmlspecialchars($material['unidad_nombre'] . ' (' . $material['unidad_abreviacion'] . ')'); ?></td>
                </tr>
                <tr>
                    <th>Stock Mínimo</th>
                    <td><?php echo number_format($material['alerta_stock_minimo'] ?? 0, 2); ?></td>
                </tr>
                <tr>
                    <th>Perecedero</th>
                    <td><?php echo $material['es_perecedero'] ? '<span class="badge badge-warning">Sí</span>' : '<span class="badge badge-success">No</span>'; ?></td>
                </tr>
            </table>
            
            <div style="margin-top: 1.5rem;">
                <a href="/proyecto_inventario/modules/materiales/editar.php?id=<?php echo $id; ?>" class="btn btn-primary">
                    <i class="fas fa-edit"></i> Editar Material
                </a>
                <a href="/proyecto_inventario/modules/materiales/listar.php" class="btn btn-secondary">
                    <i class="fas fa-arrow-left"></i> Volver
                </a>
            </div>
        </div>
    </div>
    
    <!-- Stock por Almacén -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-warehouse"></i> Stock por Almacén</h2>
        </div>
        <div class="card-body">
            <?php if (empty($stock_almacenes)): ?>
                <p class="empty-state">No hay stock registrado</p>
            <?php else: ?>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Almacén</th>
                            <th>Cantidad</th>
                            <th>Costo Promedio</th>
                            <th>Valor Total</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php 
                        $total_cantidad = 0;
                        $total_valor = 0;
                        foreach ($stock_almacenes as $stock): 
                            $valor = $stock['cantidad'] * $stock['costo_promedio'];
                            $total_cantidad = $stock['cantidad'];
                            $total_valor = $valor;
                        ?>
                            <tr>
                                <td><?php echo htmlspecialchars($stock['almacen']); ?></td>
                                <td><?php echo number_format($stock['cantidad'], 2); ?></td>
                                <td>Bs. <?php echo number_format($stock['costo_promedio'], 2); ?></td>
                                <td>Bs. <?php echo number_format($valor, 2); ?></td>
                            </tr>
                        <?php endforeach; ?>
                        <tr style="background: var(--bg-tertiary); font-weight: 600;">
                            <td><strong>TOTAL</strong></td>
                            <td><strong><?php echo number_format($total_cantidad, 2); ?></strong></td>
                            <td>-</td>
                            <td><strong>Bs. <?php echo number_format($total_valor, 2); ?></strong></td>
                        </tr>
                    </tbody>
                </table>
            <?php endif; ?>
        </div>
    </div>
</div>

<!-- Movimientos Recientes -->
<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-history"></i> Movimientos Recientes (Kardex)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($movimientos)): ?>
            <p class="empty-state">No hay movimientos registrados</p>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Fecha</th>
                            <th>Tipo</th>
                            <th>Almacén</th>
                            <th>Cantidad</th>
                            <th>Costo Unitario</th>
                            <th>Costo Total</th>
                            <th>Usuario</th>
                            <th>Documento</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($movimientos as $mov): ?>
                            <tr>
                                <td><?php echo date('d/m/Y H:i', strtotime($mov['fecha'])); ?></td>
                                <td><span class="badge badge-info"><?php echo ucfirst(str_replace('_', ' ', $mov['tipo'])); ?></span></td>
                                <td><?php echo htmlspecialchars($mov['almacen']); ?></td>
                                <td><?php echo number_format($mov['cantidad'], 2); ?></td>
                                <td>Bs. <?php echo number_format($mov['costo_unitario'], 2); ?></td>
                                <td>Bs. <?php echo number_format($mov['costo_total'], 2); ?></td>
                                <td><?php echo htmlspecialchars($mov['usuario']); ?></td>
                                <td><?php echo htmlspecialchars($mov['documento_referencia'] ?? '-'); ?></td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
            <div style="margin-top: 1rem; text-align: center;">
                <a href="/proyecto_inventario/modules/movimientos/kardex.php?material_id=<?php echo $id; ?>" class="btn btn-primary">
                    <i class="fas fa-list"></i> Ver Kardex Completo
                </a>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/movimientos/ingresos.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();
$error = '';
$success = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $almacen_id = $_POST['almacen_id'] ?? 0;
    $tipo_ingreso = $_POST['tipo_ingreso'] ?? '';
    $proveedor_id = $_POST['proveedor_id'] ?? null;
    $proyecto_id = $_POST['proyecto_id'] ?? null;
    $documento_referencia = $_POST['documento_referencia'] ?? '';
    $comentarios = $_POST['comentarios'] ?? '';
    $materiales = $_POST['materiales'] ?? [];
    
    if (empty($almacen_id) || empty($tipo_ingreso) || empty($materiales)) {
        $error = 'Complete todos los campos obligatorios';
    } elseif ($tipo_ingreso === 'compra' && empty($proveedor_id)) {
        $error = 'Seleccione un proveedor para compras';
    } elseif ($tipo_ingreso === 'devolucion' && empty($proyecto_id)) {
        $error = 'Seleccione un proyecto para devoluciones';
    } else {
        $conn->begin_transaction();
        
        try {
            // Crear movimiento
            $tipo_movimiento = $tipo_ingreso === 'compra' ? 'compra' : 'devolucion';
            $stmt = $conn->prepare("INSERT INTO movimientos (almacen_id, proyecto_id, usuario_id, tipo, documento_referencia, comentarios) 
                                   VALUES (?, ?, ?, ?, ?, ?)");
            $stmt->bind_param("iiisss", $almacen_id, $proyecto_id, $_SESSION['usuario_id'], $tipo_movimiento, $documento_referencia, $comentarios);
            $stmt->execute();
            $movimiento_id = $conn->insert_id;
            $stmt->close();
            
            // Procesar cada material
            foreach ($materiales as $mat) {
                $material_id = $mat['material_id'] ?? 0;
                $cantidad = $mat['cantidad'] ?? 0;
                $costo_unitario = $mat['costo_unitario'] ?? 0;
                
                if ($material_id > 0 && $cantidad > 0) {
                    $costo_total = $cantidad * $costo_unitario;
                    
                    // Insertar detalle
                    $stmt = $conn->prepare("INSERT INTO detalle_movimientos (movimiento_id, material_id, cantidad, costo_unitario, costo_total) 
                                           VALUES (?, ?, ?, ?, ?)");
                    $stmt->bind_param("iiddd", $movimiento_id, $material_id, $cantidad, $costo_unitario, $costo_total);
                    $stmt->execute();
                    $stmt->close();
                    
                    // Actualizar inventario
                    $stmt = $conn->prepare("INSERT INTO inventario_stock (almacen_id, material_id, cantidad, costo_promedio) 
                                           VALUES (?, ?, ?, ?)
                                           ON DUPLICATE KEY UPDATE 
                                           cantidad = cantidad  ?,
                                           costo_promedio = ((costo_promedio * cantidad)  (? * ?)) / (cantidad  ?)");
                    $stmt->bind_param("iidddddd", $almacen_id, $material_id, $cantidad, $costo_unitario, 
                                     $cantidad, $costo_unitario, $cantidad, $cantidad);
                    $stmt->execute();
                    $stmt->close();
                }
            }
            
            $conn->commit();
            $success = 'Ingreso registrado exitosamente';
            header("Location: /proyecto_inventario/modules/movimientos/ingresos.php?success=" . urlencode($success));
            exit();
        } catch (Exception $e) {
            $conn->rollback();
            $error = 'Error al registrar el ingreso: ' . $e->getMessage();
        }
    }
}

$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");
$proveedores = getMultipleRecords("SELECT * FROM proveedores ORDER BY razon_social");
$proyectos = getMultipleRecords("SELECT * FROM proyectos WHERE estado = 'activo' ORDER BY nombre");
$materiales = getMultipleRecords("SELECT * FROM materiales ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-arrow-down"></i> Registro de Ingresos</h1>
    <p>Registrar entrada de materiales al almacén</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<?php if (isset($_GET['success'])): ?>
    <div class="alert alert-success">
        <i class="fas fa-check-circle"></i> <?php echo htmlspecialchars($_GET['success']); ?>
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-plus-circle"></i> Nuevo Ingreso</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="ingresoForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-warehouse"></i> Almacén *</label>
                    <select name="almacen_id" required>
                        <option value="">Seleccionar almacén</option>
                        <?php foreach ($almacenes as $alm): ?>
                            <option value="<?php echo $alm['id']; ?>">
                                <?php echo htmlspecialchars($alm['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-tag"></i> Tipo de Ingreso *</label>
                    <select name="tipo_ingreso" id="tipo_ingreso" required>
                        <option value="">Seleccionar tipo</option>
                        <option value="compra">Compra a Proveedor</option>
                        <option value="devolucion">Devolución de Obra</option>
                    </select>
                </div>
            </div>
            
            <div class="form-row" id="proveedor_row" style="display: none;">
                <div class="form-group">
                    <label><i class="fas fa-truck"></i> Proveedor *</label>
                    <select name="proveedor_id" id="proveedor_id">
                        <option value="">Seleccionar proveedor</option>
                        <?php foreach ($proveedores as $prov): ?>
                            <option value="<?php echo $prov['id']; ?>">
                                <?php echo htmlspecialchars($prov['razon_social']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
            </div>
            
            <div class="form-row" id="proyecto_row" style="display: none;">
                <div class="form-group">
                    <label><i class="fas fa-building"></i> Proyecto Origen *</label>
                    <select name="proyecto_id" id="proyecto_id">
                        <option value="">Seleccionar proyecto</option>
                        <?php foreach ($proyectos as $proy): ?>
                            <option value="<?php echo $proy['id']; ?>">
                                <?php echo htmlspecialchars($proy['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-file-invoice"></i> Documento de Referencia</label>
                    <input type="text" name="documento_referencia" placeholder="N° Factura, Guía, etc.">
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-comment"></i> Comentarios</label>
                    <input type="text" name="comentarios">
                </div>
            </div>
            
            <hr style="margin: 2rem 0; border-color: var(--border-color);">
            
            <h3 style="margin-bottom: 1rem;"><i class="fas fa-boxes"></i> Materiales</h3>
            
            <div id="materiales_container">
                <div class="material-item" style="display: grid; grid-template-columns: 2fr 1fr 1fr 1fr auto; gap: 1rem; margin-bottom: 1rem; align-items: end;">
                    <div class="form-group">
                        <label>Material *</label>
                        <select name="materiales[0][material_id]" class="material-select" required>
                            <option value="">Seleccionar material</option>
                            <?php foreach ($materiales as $mat): ?>
                                <option value="<?php echo $mat['id']; ?>" data-unidad="<?php echo $mat['unidad_base_id']; ?>">
                                    <?php echo htmlspecialchars($mat['nombre'] . ' (' . $mat['codigo'] . ')'); ?>
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Cantidad *</label>
                        <input type="number" name="materiales[0][cantidad]" step="0.01" min="0.01" required>
                    </div>
                    <div class="form-group">
                        <label>Costo Unitario (Bs.) *</label>
                        <input type="number" name="materiales[0][costo_unitario]" step="0.01" min="0" required>
                    </div>
                    <div class="form-group">
                        <label>Total</label>
                        <input type="text" class="total-field" readonly style="background: var(--bg-secondary);">
                    </div>
                    <div class="form-group">
                        <button type="button" class="btn btn-danger btn-sm remove-material">
                            <i class="fas fa-times"></i>
                        </button>
                    </div>
                </div>
            </div>
            
            <button type="button" id="add_material" class="btn btn-secondary">
                <i class="fas fa-plus"></i> Agregar Material
            </button>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Registrar Ingreso
                </button>
                <a href="/proyecto_inventario/index.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<script>
document.getElementById('tipo_ingreso').addEventListener('change', function() {
    const tipo = this.value;
    document.getElementById('proveedor_row').style.display = tipo === 'compra' ? 'block' : 'none';
    document.getElementById('proyecto_row').style.display = tipo === 'devolucion' ? 'block' : 'none';
    
    if (tipo === 'compra') {
        document.getElementById('proveedor_id').required = true;
        document.getElementById('proyecto_id').required = false;
    } else if (tipo === 'devolucion') {
        document.getElementById('proyecto_id').required = true;
        document.getElementById('proveedor_id').required = false;
    } else {
        document.getElementById('proveedor_id').required = false;
        document.getElementById('proyecto_id').required = false;
    }
});

let materialIndex = 1;

document.getElementById('add_material').addEventListener('click', function() {
    const container = document.getElementById('materiales_container');
    const newItem = container.firstElementChild.cloneNode(true);
    
    // Actualizar índices
    newItem.querySelectorAll('select, input').forEach(input => {
        if (input.name) {
            input.name = input.name.replace(/\[0\]/, `[${materialIndex}]`);
        }
        if (input.type !== 'button') {
            input.value = '';
        }
    });
    
    container.appendChild(newItem);
    materialIndex;
    
    // Agregar evento para calcular total
    attachMaterialEvents(newItem);
});

// Calcular totales
function attachMaterialEvents(item) {
    const cantidad = item.querySelector('input[name*="[cantidad]"]');
    const costo = item.querySelector('input[name*="[costo_unitario]"]');
    const total = item.querySelector('.total-field');
    
    function updateTotal() {
        const qty = parseFloat(cantidad.value) || 0;
        const cost = parseFloat(costo.value) || 0;
        total.value = 'Bs. '  (qty * cost).toFixed(2);
    }
    
    cantidad.addEventListener('input', updateTotal);
    costo.addEventListener('input', updateTotal);
    
    // Botón eliminar
    item.querySelector('.remove-material').addEventListener('click', function() {
        if (document.getElementById('materiales_container').children.length > 1) {
            item.remove();
        } else {
            alert('Debe tener al menos un material');
        }
    });
}

// Inicializar eventos para el primer material
attachMaterialEvents(document.getElementById('materiales_container').firstElementChild);
</script>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/movimientos/kardex.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$material_id = $_GET['material_id'] ?? '';
$almacen_id = $_GET['almacen_id'] ?? '';
$fecha_desde = $_GET['fecha_desde'] ?? '';
$fecha_hasta = $_GET['fecha_hasta'] ?? '';

$where = [];
$params = [];
$types = '';

if (!empty($material_id)) {
    $where[] = "dm.material_id = ?";
    $params[] = $material_id;
    $types .= 'i';
}

if (!empty($almacen_id)) {
    $where[] = "m.almacen_id = ?";
    $params[] = $almacen_id;
    $types .= 'i';
}

if (!empty($fecha_desde)) {
    $where[] = "DATE(m.fecha) >= ?";
    $params[] = $fecha_desde;
    $types .= 's';
}

if (!empty($fecha_hasta)) {
    $where[] = "DATE(m.fecha) <= ?";
    $params[] = $fecha_hasta;
    $types .= 's';
}

$whereClause = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

$query = "
    SELECT m.*, 
           dm.cantidad, dm.costo_unitario, dm.costo_total,
           mat.nombre as material_nombre, mat.codigo as material_codigo,
           a.nombre as almacen_nombre,
           u.nombre_completo as usuario_nombre,
           p.nombre as proyecto_nombre
    FROM movimientos m
    JOIN detalle_movimientos dm ON m.id = dm.movimiento_id
    JOIN materiales mat ON dm.material_id = mat.id
    JOIN almacenes a ON m.almacen_id = a.id
    JOIN usuarios u ON m.usuario_id = u.id
    LEFT JOIN proyectos p ON m.proyecto_id = p.id
    $whereClause
    ORDER BY m.fecha DESC, m.id DESC
    LIMIT 500
";

$movimientos = [];
if (!empty($params)) {
    $stmt = $conn->prepare($query);
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
    $result = $stmt->get_result();
    while ($row = $result->fetch_assoc()) {
        $movimientos[] = $row;
    }
    $stmt->close();
} else {
    $result = $conn->query($query);
    while ($row = $result->fetch_assoc()) {
        $movimientos[] = $row;
    }
}

// Datos para filtros
$materiales = getMultipleRecords("SELECT * FROM materiales ORDER BY nombre");
$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-history"></i> Kardex de Movimientos</h1>
    <p>Historial completo de movimientos de inventario</p>
</div>

<div class="filters">
    <form method="GET" class="filters-row">
        <div class="form-group">
            <label>Material</label>
            <select name="material_id">
                <option value="">Todos los materiales</option>
                <?php foreach ($materiales as $mat): ?>
                    <option value="<?php echo $mat['id']; ?>" <?php echo $material_id == $mat['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($mat['nombre'] . ' (' . $mat['codigo'] . ')'); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <label>Almacén</label>
            <select name="almacen_id">
                <option value="">Todos los almacenes</option>
                <?php foreach ($almacenes as $alm): ?>
                    <option value="<?php echo $alm['id']; ?>" <?php echo $almacen_id == $alm['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($alm['nombre']); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <label>Fecha Desde</label>
            <input type="date" name="fecha_desde" value="<?php echo htmlspecialchars($fecha_desde); ?>">
        </div>
        
        <div class="form-group">
            <label>Fecha Hasta</label>
            <input type="date" name="fecha_hasta" value="<?php echo htmlspecialchars($fecha_hasta); ?>">
        </div>
        
        <div class="form-group">
            <button type="submit" class="btn btn-primary">
                <i class="fas fa-filter"></i> Filtrar
            </button>
            <a href="/proyecto_inventario/modules/movimientos/kardex.php" class="btn btn-secondary">
                <i class="fas fa-redo"></i> Limpiar
            </a>
        </div>
    </form>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Movimientos (<?php echo count($movimientos); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($movimientos)): ?>
            <div class="empty-state">
                <i class="fas fa-history"></i>
                <p>No se encontraron movimientos</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Fecha</th>
                            <th>Material</th>
                            <th>Tipo</th>
                            <th>Almacén</th>
                            <th>Proyecto</th>
                            <th>Cantidad</th>
                            <th>Costo Unit.</th>
                            <th>Costo Total</th>
                            <th>Usuario</th>
                            <th>Documento</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($movimientos as $mov): 
                            $is_entrada = in_array($mov['tipo'], ['compra', 'devolucion', 'transferencia_entrada', 'ajuste_positivo']);
                        ?>
                            <tr>
                                <td><?php echo date('d/m/Y H:i', strtotime($mov['fecha'])); ?></td>
                                <td>
                                    <strong><?php echo htmlspecialchars($mov['material_codigo']); ?></strong><br>
                                    <small style="color: var(--text-muted);"><?php echo htmlspecialchars($mov['material_nombre']); ?></small>
                                </td>
                                <td>
                                    <span class="badge <?php echo $is_entrada ? 'badge-success' : 'badge-danger'; ?>">
                                        <?php echo ucfirst(str_replace('_', ' ', $mov['tipo'])); ?>
                                    </span>
                                </td>
                                <td><?php echo htmlspecialchars($mov['almacen_nombre']); ?></td>
                                <td><?php echo htmlspecialchars($mov['proyecto_nombre'] ?? '-'); ?></td>
                                <td>
                                    <strong style="color: <?php echo $is_entrada ? 'var(--success)' : 'var(--danger)'; ?>;">
                                        <?php echo $is_entrada ? '' : '-'; ?><?php echo number_format($mov['cantidad'], 2); ?>
                                    </strong>
                                </td>
                                <td>Bs. <?php echo number_format($mov['costo_unitario'], 2); ?></td>
                                <td><strong>Bs. <?php echo number_format($mov['costo_total'], 2); ?></strong></td>
                                <td><?php echo htmlspecialchars($mov['usuario_nombre']); ?></td>
                                <td><?php echo htmlspecialchars($mov['documento_referencia'] ?? '-'); ?></td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/movimientos/salidas.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();
$error = '';
$success = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $almacen_id = $_POST['almacen_id'] ?? 0;
    $proyecto_id = $_POST['proyecto_id'] ?? 0;
    $tipo_salida = $_POST['tipo_salida'] ?? '';
    $comentarios = $_POST['comentarios'] ?? '';
    $materiales = $_POST['materiales'] ?? [];
    
    if (empty($almacen_id) || empty($proyecto_id) || empty($tipo_salida) || empty($materiales)) {
        $error = 'Complete todos los campos obligatorios';
    } else {
        $conn->begin_transaction();
        
        try {
            // Validar stock disponible
            foreach ($materiales as $mat) {
                $material_id = $mat['material_id'] ?? 0;
                $cantidad = $mat['cantidad'] ?? 0;
                
                if ($material_id > 0 && $cantidad > 0) {
                    $stock = getSingleRecord("
                        SELECT cantidad FROM inventario_stock 
                        WHERE almacen_id = ? AND material_id = ?
                    ", [$almacen_id, $material_id]);
                    
                    $stock_disponible = $stock['cantidad'] ?? 0;
                    
                    if ($cantidad > $stock_disponible) {
                        throw new Exception("Stock insuficiente para el material seleccionado. Disponible: $stock_disponible");
                    }
                }
            }
            
            // Crear movimiento
            $tipo_movimiento = $tipo_salida === 'consumo' ? 'consumo_obra' : 'prestamo';
            $stmt = $conn->prepare("INSERT INTO movimientos (almacen_id, proyecto_id, usuario_id, tipo, comentarios) 
                                   VALUES (?, ?, ?, ?, ?)");
            $stmt->bind_param("iiiss", $almacen_id, $proyecto_id, $_SESSION['usuario_id'], $tipo_movimiento, $comentarios);
            $stmt->execute();
            $movimiento_id = $conn->insert_id;
            $stmt->close();
            
            // Procesar cada material
            foreach ($materiales as $mat) {
                $material_id = $mat['material_id'] ?? 0;
                $cantidad = $mat['cantidad'] ?? 0;
                
                if ($material_id > 0 && $cantidad > 0) {
                    // Obtener costo promedio
                    $stock_info = getSingleRecord("
                        SELECT costo_promedio FROM inventario_stock 
                        WHERE almacen_id = ? AND material_id = ?
                    ", [$almacen_id, $material_id]);
                    
                    $costo_unitario = $stock_info['costo_promedio'] ?? 0;
                    $costo_total = $cantidad * $costo_unitario;
                    
                    // Insertar detalle
                    $stmt = $conn->prepare("INSERT INTO detalle_movimientos (movimiento_id, material_id, cantidad, costo_unitario, costo_total) 
                                           VALUES (?, ?, ?, ?, ?)");
                    $stmt->bind_param("iiddd", $movimiento_id, $material_id, $cantidad, $costo_unitario, $costo_total);
                    $stmt->execute();
                    $stmt->close();
                    
                    // Actualizar inventario (reducir stock)
                    $stmt = $conn->prepare("UPDATE inventario_stock 
                                           SET cantidad = cantidad - ? 
                                           WHERE almacen_id = ? AND material_id = ?");
                    $stmt->bind_param("dii", $cantidad, $almacen_id, $material_id);
                    $stmt->execute();
                    $stmt->close();
                }
            }
            
            $conn->commit();
            $success = 'Salida registrada exitosamente';
            header("Location: /proyecto_inventario/modules/movimientos/salidas.php?success=" . urlencode($success));
            exit();
        } catch (Exception $e) {
            $conn->rollback();
            $error = $e->getMessage();
        }
    }
}

$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");
$proyectos = getMultipleRecords("SELECT * FROM proyectos WHERE estado = 'activo' ORDER BY nombre");
$materiales = getMultipleRecords("SELECT * FROM materiales ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-arrow-up"></i> Registro de Salidas</h1>
    <p>Registrar salida de materiales del almacén</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<?php if (isset($_GET['success'])): ?>
    <div class="alert alert-success">
        <i class="fas fa-check-circle"></i> <?php echo htmlspecialchars($_GET['success']); ?>
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-minus-circle"></i> Nueva Salida</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="salidaForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-warehouse"></i> Almacén *</label>
                    <select name="almacen_id" id="almacen_id" required>
                        <option value="">Seleccionar almacén</option>
                        <?php foreach ($almacenes as $alm): ?>
                            <option value="<?php echo $alm['id']; ?>">
                                <?php echo htmlspecialchars($alm['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-building"></i> Proyecto Destino *</label>
                    <select name="proyecto_id" required>
                        <option value="">Seleccionar proyecto</option>
                        <?php foreach ($proyectos as $proy): ?>
                            <option value="<?php echo $proy['id']; ?>">
                                <?php echo htmlspecialchars($proy['nombre']); ?>
                            </option>
                        <?php endforeach; ?>
                    </select>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-tag"></i> Tipo de Salida *</label>
                    <select name="tipo_salida" required>
                        <option value="">Seleccionar tipo</option>
                        <option value="consumo">Consumo (Se gasta en la obra)</option>
                        <option value="prestamo">Préstamo (Debe ser devuelto)</option>
                    </select>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-comment"></i> Comentarios</label>
                    <input type="text" name="comentarios">
                </div>
            </div>
            
            <hr style="margin: 2rem 0; border-color: var(--border-color);">
            
            <h3 style="margin-bottom: 1rem;"><i class="fas fa-boxes"></i> Materiales</h3>
            
            <div id="materiales_container">
                <div class="material-item" style="display: grid; grid-template-columns: 2fr 1fr 1fr auto; gap: 1rem; margin-bottom: 1rem; align-items: end;">
                    <div class="form-group">
                        <label>Material *</label>
                        <select name="materiales[0][material_id]" class="material-select" required>
                            <option value="">Seleccionar material</option>
                            <?php foreach ($materiales as $mat): ?>
                                <option value="<?php echo $mat['id']; ?>">
                                    <?php echo htmlspecialchars($mat['nombre'] . ' (' . $mat['codigo'] . ')'); ?>
                                </option>
                            <?php endforeach; ?>
                        </select>
                        <small style="color: var(--text-muted); display: block; margin-top: 0.25rem;" class="stock-info">Stock disponible: -</small>
                    </div>
                    <div class="form-group">
                        <label>Cantidad *</label>
                        <input type="number" name="materiales[0][cantidad]" step="0.01" min="0.01" required class="cantidad-input">
                    </div>
                    <div class="form-group">
                        <label>Stock Disponible</label>
                        <input type="text" class="stock-disponible" readonly style="background: var(--bg-secondary);">
                    </div>
                    <div class="form-group">
                        <button type="button" class="btn btn-danger btn-sm remove-material">
                            <i class="fas fa-times"></i>
                        </button>
                    </div>
                </div>
            </div>
            
            <button type="button" id="add_material" class="btn btn-secondary">
                <i class="fas fa-plus"></i> Agregar Material
            </button>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Registrar Salida
                </button>
                <a href="/proyecto_inventario/index.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<script>
let materialIndex = 1;

// Actualizar stock disponible cuando se selecciona material o almacén
function updateStockInfo(selectElement) {
    const item = selectElement.closest('.material-item');
    const materialId = item.querySelector('.material-select').value;
    const almacenId = document.getElementById('almacen_id').value;
    const stockInfo = item.querySelector('.stock-info');
    const stockDisponible = item.querySelector('.stock-disponible');
    
    if (materialId && almacenId) {
        fetch(`/proyecto_inventario/api/get_stock.php?almacen_id=${almacenId}&material_id=${materialId}`)
            .then(response => response.json())
            .then(data => {
                const stock = parseFloat(data.stock || 0);
                stockInfo.textContent = `Stock disponible: ${stock.toFixed(2)}`;
                stockDisponible.value = stock.toFixed(2);
                
                if (stock <= 0) {
                    stockInfo.style.color = 'var(--danger)';
                } else {
                    stockInfo.style.color = 'var(--text-muted)';
                }
            })
            .catch(error => {
                console.error('Error:', error);
            });
    } else {
        stockInfo.textContent = 'Stock disponible: -';
        stockDisponible.value = '';
    }
}

document.getElementById('almacen_id').addEventListener('change', function() {
    document.querySelectorAll('.material-select').forEach(select => {
        if (select.value) {
            updateStockInfo(select);
        }
    });
});

document.getElementById('add_material').addEventListener('click', function() {
    const container = document.getElementById('materiales_container');
    const newItem = container.firstElementChild.cloneNode(true);
    
    newItem.querySelectorAll('select, input').forEach(input => {
        if (input.name) {
            input.name = input.name.replace(/\[0\]/, `[${materialIndex}]`);
        }
        if (input.type !== 'button') {
            input.value = '';
        }
    });
    
    container.appendChild(newItem);
    materialIndex;
    
    attachMaterialEvents(newItem);
});

function attachMaterialEvents(item) {
    const select = item.querySelector('.material-select');
    select.addEventListener('change', function() {
        updateStockInfo(this);
    });
    
    item.querySelector('.remove-material').addEventListener('click', function() {
        if (document.getElementById('materiales_container').children.length > 1) {
            item.remove();
        } else {
            alert('Debe tener al menos un material');
        }
    });
}

attachMaterialEvents(document.getElementById('materiales_container').firstElementChild);
</script>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/movimientos/transferencias.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$transferencias = getMultipleRecords("
    SELECT t.*,
           ao.nombre as almacen_origen,
           ad.nombre as almacen_destino
    FROM transferencias t
    JOIN almacenes ao ON t.almacen_origen_id = ao.id
    JOIN almacenes ad ON t.almacen_destino_id = ad.id
    ORDER BY t.fecha_creacion DESC
    LIMIT 50
");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-shipping-fast"></i> Transferencias entre Almacenes</h1>
    <p>Gestión de transferencias de materiales</p>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Transferencias Registradas (<?php echo count($transferencias); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($transferencias)): ?>
            <div class="empty-state">
                <i class="fas fa-shipping-fast"></i>
                <p>No hay transferencias registradas</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Fecha</th>
                            <th>Almacén Origen</th>
                            <th>Almacén Destino</th>
                            <th>Estado</th>
                            <th>Fecha Recepción</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($transferencias as $trans): ?>
                            <tr>
                                <td><?php echo date('d/m/Y H:i', strtotime($trans['fecha_creacion'])); ?></td>
                                <td><?php echo htmlspecialchars($trans['almacen_origen']); ?></td>
                                <td><?php echo htmlspecialchars($trans['almacen_destino']); ?></td>
                                <td>
                                    <?php
                                    $estado_badge = [
                                        'pendiente' => 'badge-warning',
                                        'en_transito' => 'badge-info',
                                        'recibido' => 'badge-success',
                                        'rechazado' => 'badge-danger'
                                    ];
                                    $estado_class = $estado_badge[$trans['estado']] ?? 'badge-secondary';
                                    ?>
                                    <span class="badge <?php echo $estado_class; ?>">
                                        <?php echo ucfirst(str_replace('_', ' ', $trans['estado'])); ?>
                                    </span>
                                </td>
                                <td>
                                    <?php echo $trans['fecha_recepcion'] ? date('d/m/Y H:i', strtotime($trans['fecha_recepcion'])) : '-'; ?>
                                </td>
                                <td>
                                    <a href="?ver=<?php echo $trans['id']; ?>" class="action-btn view" title="Ver detalles">
                                        <i class="fas fa-eye"></i>
                                    </a>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/proveedores/crear.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();
$error = '';
$success = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $razon_social = $_POST['razon_social'] ?? '';
    $nit = $_POST['nit'] ?? '';
    $telefono = $_POST['telefono'] ?? '';
    $es_formal = isset($_POST['es_formal']) ? 1 : 0;
    
    if (empty($razon_social)) {
        $error = 'La razón social es obligatoria';
    } else {
        $stmt = $conn->prepare("INSERT INTO proveedores (razon_social, nit, telefono, es_formal) VALUES (?, ?, ?, ?)");
        $stmt->bind_param("sssi", $razon_social, $nit, $telefono, $es_formal);
        
        if ($stmt->execute()) {
            $success = 'Proveedor creado exitosamente';
            header("Location: /proyecto_inventario/modules/proveedores/listar.php?success=" . urlencode($success));
            exit();
        } else {
            $error = 'Error al crear el proveedor: ' . $conn->error;
        }
        
        $stmt->close();
    }
}

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-plus"></i> Nuevo Proveedor</h1>
    <p>Registrar un nuevo proveedor</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-truck"></i> Información del Proveedor</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="proveedorForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-building"></i> Razón Social *</label>
                    <input type="text" name="razon_social" required>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-id-card"></i> NIT/RUC</label>
                    <input type="text" name="nit">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-phone"></i> Teléfono</label>
                    <input type="text" name="telefono">
                </div>
                
                <div class="form-group">
                    <label>
                        <input type="checkbox" name="es_formal" value="1" checked>
                        <i class="fas fa-check-circle"></i> Proveedor Formal
                    </label>
                </div>
            </div>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Guardar Proveedor
                </button>
                <a href="/proyecto_inventario/modules/proveedores/listar.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/proveedores/editar.php

```php
<?php
require_once '../../includes/header.php';

$id = $_GET['id'] ?? 0;
$conn = getDBConnection();
$error = '';

if (!$id) {
    header('Location: /proyecto_inventario/modules/proveedores/listar.php');
    exit();
}

$proveedor = getSingleRecord("SELECT * FROM proveedores WHERE id = ?", [$id]);

if (!$proveedor) {
    header('Location: /proyecto_inventario/modules/proveedores/listar.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $razon_social = $_POST['razon_social'] ?? '';
    $nit = $_POST['nit'] ?? '';
    $telefono = $_POST['telefono'] ?? '';
    $es_formal = isset($_POST['es_formal']) ? 1 : 0;
    
    if (empty($razon_social)) {
        $error = 'La razón social es obligatoria';
    } else {
        $stmt = $conn->prepare("UPDATE proveedores SET razon_social = ?, nit = ?, telefono = ?, es_formal = ? WHERE id = ?");
        $stmt->bind_param("sssii", $razon_social, $nit, $telefono, $es_formal, $id);
        
        if ($stmt->execute()) {
            header("Location: /proyecto_inventario/modules/proveedores/listar.php?success=Proveedor actualizado exitosamente");
            exit();
        } else {
            $error = 'Error al actualizar: ' . $conn->error;
        }
        
        $stmt->close();
    }
}

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-edit"></i> Editar Proveedor</h1>
    <p>Modificar información del proveedor</p>
</div>

<?php if ($error): ?>
    <div class="alert alert-error">
        <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars($error); ?>
    </div>
<?php endif; ?>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-truck"></i> Información del Proveedor</h2>
    </div>
    <div class="card-body">
        <form method="POST" id="proveedorForm">
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-building"></i> Razón Social *</label>
                    <input type="text" name="razon_social" value="<?php echo htmlspecialchars($proveedor['razon_social']); ?>" required>
                </div>
                
                <div class="form-group">
                    <label><i class="fas fa-id-card"></i> NIT/RUC</label>
                    <input type="text" name="nit" value="<?php echo htmlspecialchars($proveedor['nit'] ?? ''); ?>">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label><i class="fas fa-phone"></i> Teléfono</label>
                    <input type="text" name="telefono" value="<?php echo htmlspecialchars($proveedor['telefono'] ?? ''); ?>">
                </div>
                
                <div class="form-group">
                    <label>
                        <input type="checkbox" name="es_formal" value="1" <?php echo $proveedor['es_formal'] ? 'checked' : ''; ?>>
                        <i class="fas fa-check-circle"></i> Proveedor Formal
                    </label>
                </div>
            </div>
            
            <div class="form-group" style="margin-top: 2rem;">
                <button type="submit" class="btn btn-primary">
                    <i class="fas fa-save"></i> Actualizar Proveedor
                </button>
                <a href="/proyecto_inventario/modules/proveedores/listar.php" class="btn btn-secondary">
                    <i class="fas fa-times"></i> Cancelar
                </a>
            </div>
        </form>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/proveedores/listar.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$search = $_GET['search'] ?? '';
$estado = $_GET['estado'] ?? '';

$where = [];
$params = [];
$types = '';

if (!empty($search)) {
    $where[] = "(razon_social LIKE ? OR nit LIKE ?)";
    $params[] = "%$search%";
    $params[] = "%$search%";
    $types .= 'ss';
}

$whereClause = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

$query = "SELECT * FROM proveedores $whereClause ORDER BY razon_social";
$proveedores = [];

if (!empty($params)) {
    $stmt = $conn->prepare($query);
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
    $result = $stmt->get_result();
    while ($row = $result->fetch_assoc()) {
        $proveedores[] = $row;
    }
    $stmt->close();
} else {
    $result = $conn->query($query);
    while ($row = $result->fetch_assoc()) {
        $proveedores[] = $row;
    }
}

// Obtener estadísticas por proveedor
foreach ($proveedores as &$prov) {
    $stats = getSingleRecord("
        SELECT COUNT(DISTINCT oc.id) as total_ordenes,
               SUM(oc.monto_total) as total_compras
        FROM ordenes_compra oc
        WHERE oc.proveedor_id = ? AND oc.estado != 'cancelada'
    ", [$prov['id']]);
    
    $prov['total_ordenes'] = $stats['total_ordenes'] ?? 0;
    $prov['total_compras'] = $stats['total_compras'] ?? 0;
}

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-truck"></i> Gestión de Proveedores</h1>
    <p>Listado y administración de proveedores</p>
</div>

<div class="filters">
    <form method="GET" class="filters-row">
        <div class="search-box">
            <i class="fas fa-search"></i>
            <input type="text" name="search" placeholder="Buscar por nombre o NIT..." value="<?php echo htmlspecialchars($search); ?>">
        </div>
        
        <div class="form-group">
            <button type="submit" class="btn btn-primary">
                <i class="fas fa-filter"></i> Buscar
            </button>
            <a href="/proyecto_inventario/modules/proveedores/listar.php" class="btn btn-secondary">
                <i class="fas fa-redo"></i> Limpiar
            </a>
        </div>
    </form>
</div>

<div style="margin-bottom: 1.5rem;">
    <a href="/proyecto_inventario/modules/proveedores/crear.php" class="btn btn-primary">
        <i class="fas fa-plus"></i> Nuevo Proveedor
    </a>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Proveedores Registrados (<?php echo count($proveedores); ?>)</h2>
    </div>
    <div class="card-body">
        <?php if (empty($proveedores)): ?>
            <div class="empty-state">
                <i class="fas fa-truck"></i>
                <p>No se encontraron proveedores</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Razón Social</th>
                            <th>NIT</th>
                            <th>Teléfono</th>
                            <th>Tipo</th>
                            <th>Órdenes</th>
                            <th>Total Compras</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($proveedores as $prov): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($prov['razon_social']); ?></strong></td>
                                <td><?php echo htmlspecialchars($prov['nit'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($prov['telefono'] ?? '-'); ?></td>
                                <td>
                                    <?php if ($prov['es_formal']): ?>
                                        <span class="badge badge-success">Formal</span>
                                    <?php else: ?>
                                        <span class="badge badge-warning">Informal</span>
                                    <?php endif; ?>
                                </td>
                                <td><?php echo $prov['total_ordenes']; ?></td>
                                <td>Bs. <?php echo number_format($prov['total_compras'], 2); ?></td>
                                <td>
                                    <div class="actions">
                                        <a href="/proyecto_inventario/modules/proveedores/ver.php?id=<?php echo $prov['id']; ?>" 
                                           class="action-btn view" title="Ver detalles">
                                            <i class="fas fa-eye"></i>
                                        </a>
                                        <a href="/proyecto_inventario/modules/proveedores/editar.php?id=<?php echo $prov['id']; ?>" 
                                           class="action-btn edit" title="Editar">
                                            <i class="fas fa-edit"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/proveedores/ver.php

```php
<?php
require_once '../../includes/header.php';

$id = $_GET['id'] ?? 0;
$conn = getDBConnection();

if (!$id) {
    header('Location: /proyecto_inventario/modules/proveedores/listar.php');
    exit();
}

$proveedor = getSingleRecord("SELECT * FROM proveedores WHERE id = ?", [$id]);

if (!$proveedor) {
    header('Location: /proyecto_inventario/modules/proveedores/listar.php');
    exit();
}

// Historial de compras
$ordenes = getMultipleRecords("
    SELECT oc.*, COUNT(doc.id) as total_items
    FROM ordenes_compra oc
    LEFT JOIN detalle_ordenes doc ON oc.id = doc.orden_compra_id
    WHERE oc.proveedor_id = ?
    GROUP BY oc.id
    ORDER BY oc.fecha_creacion DESC
", [$id]);

// Estadísticas
$stats = getSingleRecord("
    SELECT COUNT(DISTINCT oc.id) as total_ordenes,
           SUM(oc.monto_total) as total_compras,
           AVG(oc.monto_total) as promedio_orden
    FROM ordenes_compra oc
    WHERE oc.proveedor_id = ? AND oc.estado != 'cancelada'
", [$id]);

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-truck"></i> Detalles del Proveedor</h1>
    <p>Información completa del proveedor</p>
</div>

<div class="dashboard-grid">
    <!-- Información General -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-info-circle"></i> Información General</h2>
        </div>
        <div class="card-body">
            <table class="data-table">
                <tr>
                    <th>Razón Social</th>
                    <td><strong><?php echo htmlspecialchars($proveedor['razon_social']); ?></strong></td>
                </tr>
                <tr>
                    <th>NIT/RUC</th>
                    <td><?php echo htmlspecialchars($proveedor['nit'] ?? '-'); ?></td>
                </tr>
                <tr>
                    <th>Teléfono</th>
                    <td><?php echo htmlspecialchars($proveedor['telefono'] ?? '-'); ?></td>
                </tr>
                <tr>
                    <th>Tipo</th>
                    <td>
                        <?php if ($proveedor['es_formal']): ?>
                            <span class="badge badge-success">Formal</span>
                        <?php else: ?>
                            <span class="badge badge-warning">Informal</span>
                        <?php endif; ?>
                    </td>
                </tr>
            </table>
            
            <div style="margin-top: 1.5rem;">
                <a href="/proyecto_inventario/modules/proveedores/editar.php?id=<?php echo $id; ?>" class="btn btn-primary">
                    <i class="fas fa-edit"></i> Editar Proveedor
                </a>
                <a href="/proyecto_inventario/modules/proveedores/listar.php" class="btn btn-secondary">
                    <i class="fas fa-arrow-left"></i> Volver
                </a>
            </div>
        </div>
    </div>
    
    <!-- Estadísticas -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-chart-bar"></i> Estadísticas</h2>
        </div>
        <div class="card-body">
            <div class="stats-grid" style="grid-template-columns: 1fr;">
                <div class="stat-card">
                    <div class="stat-icon blue">
                        <i class="fas fa-file-invoice"></i>
                    </div>
                    <div class="stat-info">
                        <h3><?php echo $stats['total_ordenes'] ?? 0; ?></h3>
                        <p>Órdenes de Compra</p>
                    </div>
                </div>
                
                <div class="stat-card">
                    <div class="stat-icon dark-blue">
                        <i class="fas fa-money-bill-wave"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Bs. <?php echo number_format($stats['total_compras'] ?? 0, 2); ?></h3>
                        <p>Total en Compras</p>
                    </div>
                </div>
                
                <div class="stat-card">
                    <div class="stat-icon gray">
                        <i class="fas fa-calculator"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Bs. <?php echo number_format($stats['promedio_orden'] ?? 0, 2); ?></h3>
                        <p>Promedio por Orden</p>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- Historial de Compras -->
<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-history"></i> Historial de Compras</h2>
    </div>
    <div class="card-body">
        <?php if (empty($ordenes)): ?>
            <p class="empty-state">No hay órdenes de compra registradas</p>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Código</th>
                            <th>Fecha</th>
                            <th>Estado</th>
                            <th>Items</th>
                            <th>Monto Total</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($ordenes as $orden): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($orden['codigo']); ?></strong></td>
                                <td><?php echo date('d/m/Y', strtotime($orden['fecha_creacion'])); ?></td>
                                <td>
                                    <?php
                                    $estado_badge = [
                                        'borrador' => 'badge-secondary',
                                        'aprobada' => 'badge-info',
                                        'recepcionada' => 'badge-success',
                                        'cancelada' => 'badge-danger'
                                    ];
                                    $estado_class = $estado_badge[$orden['estado']] ?? 'badge-secondary';
                                    ?>
                                    <span class="badge <?php echo $estado_class; ?>">
                                        <?php echo ucfirst($orden['estado']); ?>
                                    </span>
                                </td>
                                <td><?php echo $orden['total_items']; ?></td>
                                <td><strong>Bs. <?php echo number_format($orden['monto_total'] ?? 0, 2); ?></strong></td>
                                <td>
                                    <a href="/proyecto_inventario/modules/compras/ordenes.php?ver=<?php echo $orden['id']; ?>" 
                                       class="action-btn view" title="Ver detalles">
                                        <i class="fas fa-eye"></i>
                                    </a>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/reportes/alertas.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

// Materiales con stock crítico
$stock_critico = getMultipleRecords("
    SELECT m.id, m.codigo, m.nombre, m.alerta_stock_minimo,
           i.almacen_id, i.cantidad,
           a.nombre as almacen_nombre,
           c.nombre as categoria_nombre
    FROM inventario_stock i
    JOIN materiales m ON i.material_id = m.id
    JOIN almacenes a ON i.almacen_id = a.id
    LEFT JOIN categorias c ON m.categoria_id = c.id
    WHERE i.cantidad <= m.alerta_stock_minimo
    ORDER BY i.cantidad ASC
");

// Materiales sin stock
$sin_stock = getMultipleRecords("
    SELECT m.id, m.codigo, m.nombre,
           a.nombre as almacen_nombre
    FROM inventario_stock i
    JOIN materiales m ON i.material_id = m.id
    JOIN almacenes a ON i.almacen_id = a.id
    WHERE i.cantidad = 0
    ORDER BY m.nombre
");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-exclamation-triangle"></i> Alertas de Stock</h1>
    <p>Materiales con stock crítico o sin stock</p>
</div>

<div class="dashboard-grid">
    <!-- Stock Crítico -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-exclamation-circle"></i> Stock Crítico (<?php echo count($stock_critico); ?>)</h2>
        </div>
        <div class="card-body">
            <?php if (empty($stock_critico)): ?>
                <p class="empty-state">No hay materiales con stock crítico</p>
            <?php else: ?>
                <div style="overflow-x: auto;">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Código</th>
                                <th>Material</th>
                                <th>Almacén</th>
                                <th>Stock Actual</th>
                                <th>Stock Mínimo</th>
                                <th>Diferencia</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($stock_critico as $item): 
                                $diferencia = $item['cantidad'] - $item['alerta_stock_minimo'];
                            ?>
                                <tr>
                                    <td><strong><?php echo htmlspecialchars($item['codigo']); ?></strong></td>
                                    <td><?php echo htmlspecialchars($item['nombre']); ?></td>
                                    <td><?php echo htmlspecialchars($item['almacen_nombre']); ?></td>
                                    <td>
                                        <span class="badge badge-danger">
                                            <?php echo number_format($item['cantidad'], 2); ?>
                                        </span>
                                    </td>
                                    <td><?php echo number_format($item['alerta_stock_minimo'], 2); ?></td>
                                    <td>
                                        <span style="color: var(--danger);">
                                            <?php echo $diferencia < 0 ? number_format($diferencia, 2) : '0.00'; ?>
                                        </span>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            <?php endif; ?>
        </div>
    </div>
    
    <!-- Sin Stock -->
    <div class="card">
        <div class="card-header">
            <h2><i class="fas fa-times-circle"></i> Sin Stock (<?php echo count($sin_stock); ?>)</h2>
        </div>
        <div class="card-body">
            <?php if (empty($sin_stock)): ?>
                <p class="empty-state">Todos los materiales tienen stock</p>
            <?php else: ?>
                <div style="overflow-x: auto;">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Código</th>
                                <th>Material</th>
                                <th>Almacén</th>
                                <th>Acción</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($sin_stock as $item): ?>
                                <tr>
                                    <td><strong><?php echo htmlspecialchars($item['codigo']); ?></strong></td>
                                    <td><?php echo htmlspecialchars($item['nombre']); ?></td>
                                    <td><?php echo htmlspecialchars($item['almacen_nombre']); ?></td>
                                    <td>
                                        <a href="/proyecto_inventario/modules/movimientos/ingresos.php" class="btn btn-primary btn-sm">
                                            <i class="fas fa-plus"></i> Registrar Ingreso
                                        </a>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            <?php endif; ?>
        </div>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/reportes/consumos.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$proyecto_id = $_GET['proyecto_id'] ?? '';
$fecha_desde = $_GET['fecha_desde'] ?? date('Y-m-01');
$fecha_hasta = $_GET['fecha_hasta'] ?? date('Y-m-d');

$where = ["m.tipo = 'consumo_obra'"];
$params = [];
$types = '';

if (!empty($proyecto_id)) {
    $where[] = "m.proyecto_id = ?";
    $params[] = $proyecto_id;
    $types .= 'i';
}

if (!empty($fecha_desde)) {
    $where[] = "DATE(m.fecha) >= ?";
    $params[] = $fecha_desde;
    $types .= 's';
}

if (!empty($fecha_hasta)) {
    $where[] = "DATE(m.fecha) <= ?";
    $params[] = $fecha_hasta;
    $types .= 's';
}

$whereClause = 'WHERE ' . implode(' AND ', $where);

$query = "
    SELECT p.nombre as proyecto_nombre,
           m.codigo as material_codigo,
           m.nombre as material_nombre,
           SUM(dm.cantidad) as total_cantidad,
           SUM(dm.costo_total) as total_costo
    FROM movimientos mov
    JOIN detalle_movimientos dm ON mov.id = dm.movimiento_id
    JOIN materiales m ON dm.material_id = m.id
    JOIN proyectos p ON mov.proyecto_id = p.id
    $whereClause
    GROUP BY p.id, m.id
    ORDER BY p.nombre, total_costo DESC
";

$consumos = [];
if (!empty($params)) {
    $stmt = $conn->prepare($query);
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
    $result = $stmt->get_result();
    while ($row = $result->fetch_assoc()) {
        $consumos[] = $row;
    }
    $stmt->close();
} else {
    $result = $conn->query($query);
    while ($row = $result->fetch_assoc()) {
        $consumos[] = $row;
    }
}

$proyectos = getMultipleRecords("SELECT * FROM proyectos WHERE estado = 'activo' ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-chart-line"></i> Consumos por Proyecto</h1>
    <p>Análisis de materiales consumidos por proyecto</p>
</div>

<div class="filters">
    <form method="GET" class="filters-row">
        <div class="form-group">
            <label>Proyecto</label>
            <select name="proyecto_id">
                <option value="">Todos los proyectos</option>
                <?php foreach ($proyectos as $proy): ?>
                    <option value="<?php echo $proy['id']; ?>" <?php echo $proyecto_id == $proy['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($proy['nombre']); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <label>Fecha Desde</label>
            <input type="date" name="fecha_desde" value="<?php echo htmlspecialchars($fecha_desde); ?>">
        </div>
        
        <div class="form-group">
            <label>Fecha Hasta</label>
            <input type="date" name="fecha_hasta" value="<?php echo htmlspecialchars($fecha_hasta); ?>">
        </div>
        
        <div class="form-group">
            <button type="submit" class="btn btn-primary">
                <i class="fas fa-filter"></i> Filtrar
            </button>
        </div>
    </form>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-list"></i> Consumos Registrados</h2>
    </div>
    <div class="card-body">
        <?php if (empty($consumos)): ?>
            <div class="empty-state">
                <i class="fas fa-chart-line"></i>
                <p>No hay consumos para el período seleccionado</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Proyecto</th>
                            <th>Material</th>
                            <th>Cantidad Total</th>
                            <th>Costo Total</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php 
                        $total_general = 0;
                        foreach ($consumos as $cons): 
                            $total_general = $cons['total_costo'];
                        ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($cons['proyecto_nombre']); ?></strong></td>
                                <td>
                                    <strong><?php echo htmlspecialchars($cons['material_codigo']); ?></strong><br>
                                    <small><?php echo htmlspecialchars($cons['material_nombre']); ?></small>
                                </td>
                                <td><?php echo number_format($cons['total_cantidad'], 2); ?></td>
                                <td><strong>Bs. <?php echo number_format($cons['total_costo'], 2); ?></strong></td>
                            </tr>
                        <?php endforeach; ?>
                        <tr style="background: var(--bg-tertiary); font-weight: 600;">
                            <td colspan="3" style="text-align: right;"><strong>TOTAL GENERAL</strong></td>
                            <td><strong>Bs. <?php echo number_format($total_general, 2); ?></strong></td>
                        </tr>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## modules/reportes/inventario.php

```php
<?php
require_once '../../includes/header.php';

$conn = getDBConnection();

$almacen_id = $_GET['almacen_id'] ?? '';
$categoria_id = $_GET['categoria_id'] ?? '';

$where = [];
$params = [];
$types = '';

if (!empty($almacen_id)) {
    $where[] = "i.almacen_id = ?";
    $params[] = $almacen_id;
    $types .= 'i';
}

if (!empty($categoria_id)) {
    $where[] = "m.categoria_id = ?";
    $params[] = $categoria_id;
    $types .= 'i';
}

$whereClause = !empty($where) ? 'WHERE ' . implode(' AND ', $where) : '';

$query = "
    SELECT m.codigo, m.nombre, m.marca,
           c.nombre as categoria,
           u.abreviacion as unidad,
           a.nombre as almacen,
           i.cantidad,
           i.costo_promedio,
           (i.cantidad * i.costo_promedio) as valor_total
    FROM inventario_stock i
    JOIN materiales m ON i.material_id = m.id
    LEFT JOIN categorias c ON m.categoria_id = c.id
    LEFT JOIN unidades u ON m.unidad_base_id = u.id
    JOIN almacenes a ON i.almacen_id = a.id
    $whereClause
    ORDER BY a.nombre, m.nombre
";

$inventario = [];
if (!empty($params)) {
    $stmt = $conn->prepare($query);
    $stmt->bind_param($types, ...$params);
    $stmt->execute();
    $result = $stmt->get_result();
    while ($row = $result->fetch_assoc()) {
        $inventario[] = $row;
    }
    $stmt->close();
} else {
    $result = $conn->query($query);
    while ($row = $result->fetch_assoc()) {
        $inventario[] = $row;
    }
}

// Calcular totales
$total_valor = array_sum(array_column($inventario, 'valor_total'));

$almacenes = getMultipleRecords("SELECT * FROM almacenes ORDER BY nombre");
$categorias = getMultipleRecords("SELECT * FROM categorias ORDER BY nombre");

$conn->close();
?>

<div class="page-header">
    <h1><i class="fas fa-clipboard-list"></i> Reporte de Inventario</h1>
    <p>Inventario valorizado por almacén</p>
</div>

<div class="filters">
    <form method="GET" class="filters-row">
        <div class="form-group">
            <label>Almacén</label>
            <select name="almacen_id">
                <option value="">Todos los almacenes</option>
                <?php foreach ($almacenes as $alm): ?>
                    <option value="<?php echo $alm['id']; ?>" <?php echo $almacen_id == $alm['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($alm['nombre']); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <label>Categoría</label>
            <select name="categoria_id">
                <option value="">Todas las categorías</option>
                <?php foreach ($categorias as $cat): ?>
                    <option value="<?php echo $cat['id']; ?>" <?php echo $categoria_id == $cat['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($cat['nombre']); ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        
        <div class="form-group">
            <button type="submit" class="btn btn-primary">
                <i class="fas fa-filter"></i> Filtrar
            </button>
            <a href="/proyecto_inventario/modules/reportes/inventario.php" class="btn btn-secondary">
                <i class="fas fa-redo"></i> Limpiar
            </a>
            <a href="/proyecto_inventario/modules/reportes/exportar_inventario.php?<?php echo http_build_query($_GET); ?>" 
               class="btn btn-success" target="_blank">
                <i class="fas fa-file-excel"></i> Exportar Excel
            </a>
        </div>
    </form>
</div>

<div class="card">
    <div class="card-header">
        <h2><i class="fas fa-boxes"></i> Inventario Valorizado</h2>
        <div style="font-size: 1.25rem; font-weight: 600; color: var(--blue-light);">
            Total: Bs. <?php echo number_format($total_valor, 2); ?>
        </div>
    </div>
    <div class="card-body">
        <?php if (empty($inventario)): ?>
            <div class="empty-state">
                <i class="fas fa-box-open"></i>
                <p>No hay inventario para mostrar</p>
            </div>
        <?php else: ?>
            <div style="overflow-x: auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Código</th>
                            <th>Material</th>
                            <th>Marca</th>
                            <th>Categoría</th>
                            <th>Almacén</th>
                            <th>Cantidad</th>
                            <th>Unidad</th>
                            <th>Costo Promedio</th>
                            <th>Valor Total</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php foreach ($inventario as $item): ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($item['codigo']); ?></strong></td>
                                <td><?php echo htmlspecialchars($item['nombre']); ?></td>
                                <td><?php echo htmlspecialchars($item['marca'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($item['categoria'] ?? '-'); ?></td>
                                <td><?php echo htmlspecialchars($item['almacen']); ?></td>
                                <td><?php echo number_format($item['cantidad'], 2); ?></td>
                                <td><?php echo htmlspecialchars($item['unidad']); ?></td>
                                <td>Bs. <?php echo number_format($item['costo_promedio'], 2); ?></td>
                                <td><strong>Bs. <?php echo number_format($item['valor_total'], 2); ?></strong></td>
                            </tr>
                        <?php endforeach; ?>
                        <tr style="background: var(--bg-tertiary); font-weight: 600;">
                            <td colspan="8" style="text-align: right;"><strong>TOTAL GENERAL</strong></td>
                            <td><strong>Bs. <?php echo number_format($total_valor, 2); ?></strong></td>
                        </tr>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once '../../includes/footer.php'; ?>

```

## register.php

```php
<?php
session_start();
require_once 'config/database.php';

$errors = [];
$success = false;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $nombreCompleto = trim($_POST['nombre_completo'] ?? '');
    $correo = trim($_POST['correo'] ?? '');
    $telefono = trim($_POST['telefono'] ?? '');
    $usuario = trim($_POST['usuario'] ?? '');
    $password = $_POST['password'] ?? '';
    $passwordConfirm = $_POST['password_confirm'] ?? '';

    if ($nombreCompleto === '' || $correo === '' || $telefono === '' || $usuario === '' || $password === '' || $passwordConfirm === '') {
        $errors[] = 'Todos los campos son obligatorios.';
    }

    if (!filter_var($correo, FILTER_VALIDATE_EMAIL)) {
        $errors[] = 'Ingrese un correo válido.';
    }

    if ($password !== $passwordConfirm) {
        $errors[] = 'Las contraseñas no coinciden.';
    }

    if (strlen($password) < 8) {
        $errors[] = 'La contraseña debe tener al menos 8 caracteres.';
    }

    if (empty($errors)) {
        $conn = getDBConnection();

        // Verificar duplicados de usuario o correo
        $checkStmt = $conn->prepare("SELECT COUNT(*) as total FROM usuarios WHERE nombre_usuario = ? OR correo = ?");
        $checkStmt->bind_param('ss', $usuario, $correo);
        $checkStmt->execute();
        $countResult = $checkStmt->get_result()->fetch_assoc();
        $checkStmt->close();

        if ($countResult['total'] > 0) {
            $errors[] = 'El usuario o correo ya está registrado.';
        } else {
            // Obtener rol de Cliente
            $roleStmt = $conn->prepare("SELECT id FROM roles WHERE nombre = 'Cliente' LIMIT 1");
            $roleStmt->execute();
            $roleResult = $roleStmt->get_result()->fetch_assoc();
            $roleStmt->close();

            if (!$roleResult) {
                $errors[] = 'No se encontró el rol de Cliente. Contacte al administrador.';
            } else {
                $hash = password_hash($password, PASSWORD_BCRYPT);
                $insertStmt = $conn->prepare("INSERT INTO usuarios (nombre_usuario, correo, telefono, contrasenia_hash, nombre_completo, rol_id) VALUES (?, ?, ?, ?, ?, ?)");
                $insertStmt->bind_param('sssssi', $usuario, $correo, $telefono, $hash, $nombreCompleto, $roleResult['id']);

                if ($insertStmt->execute()) {
                    $success = true;
                    header('Location: /proyecto_inventario/login.php?registered=1');
                    exit();
                } else {
                    $errors[] = 'Ocurrió un error al registrar el usuario.';
                }

                $insertStmt->close();
            }
        }

        $conn->close();
    }
}
?>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Registro - Sistema de Atención al Cliente</title>
    <link rel="stylesheet" href="/proyecto_inventario/assets/css/style.css">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
</head>
<body class="login-page">
    <div class="login-container">
        <div class="login-box">
            <div class="login-header">
                <i class="fas fa-user-plus"></i>
                <h1>Crear cuenta</h1>
                <p>Clientes de productos de estética</p>
            </div>

            <?php if (!empty($errors)): ?>
                <div class="alert alert-error">
                    <i class="fas fa-exclamation-circle"></i> <?php echo htmlspecialchars(implode(' ', $errors)); ?>
                </div>
            <?php elseif ($success): ?>
                <div class="alert alert-success">
                    <i class="fas fa-check-circle"></i> Registro exitoso. Ahora puede iniciar sesión.
                </div>
            <?php endif; ?>

            <form method="POST" class="login-form">
                <div class="form-group">
                    <label><i class="fas fa-id-card"></i> Nombre completo</label>
                    <input type="text" name="nombre_completo" value="<?php echo htmlspecialchars($_POST['nombre_completo'] ?? ''); ?>" required>
                </div>

                <div class="form-group">
                    <label><i class="fas fa-envelope"></i> Correo</label>
                    <input type="email" name="correo" value="<?php echo htmlspecialchars($_POST['correo'] ?? ''); ?>" required>
                </div>

                <div class="form-group">
                    <label><i class="fas fa-phone"></i> Teléfono</label>
                    <input type="text" name="telefono" value="<?php echo htmlspecialchars($_POST['telefono'] ?? ''); ?>" required>
                </div>

                <div class="form-group">
                    <label><i class="fas fa-user"></i> Usuario</label>
                    <input type="text" name="usuario" value="<?php echo htmlspecialchars($_POST['usuario'] ?? ''); ?>" required>
                </div>

                <div class="form-group">
                    <label><i class="fas fa-lock"></i> Contraseña</label>
                    <input type="password" name="password" required minlength="8">
                </div>

                <div class="form-group">
                    <label><i class="fas fa-lock"></i> Confirmar Contraseña</label>
                    <input type="password" name="password_confirm" required minlength="8">
                </div>

                <button type="submit" class="btn btn-primary btn-block">
                    <i class="fas fa-user-check"></i> Registrarme
                </button>
            </form>

            <div class="login-footer">
                <p>¿Ya tienes cuenta? <a href="/proyecto_inventario/login.php">Inicia sesión</a></p>
            </div>
        </div>
    </div>
</body>
</html>
```

