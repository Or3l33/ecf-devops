<?php
require __DIR__ . '/vendor/autoload.php';
use Ramsey\Uuid\Uuid;

echo '<meta charset="utf-8"><h1>Conteneur ecf-php</h1>';
echo '<p>PHP ' . PHP_VERSION . '</p>';
echo '<p>Extensions : ' . implode(', ', array_intersect(['pdo_mysql', 'mysqli', 'zip', 'intl'], get_loaded_extensions())) . '</p>';
echo '<p>UUID généré par la bibliothèque Composer ramsey/uuid : ' . Uuid::uuid4() . '</p>';
echo '<p>Version de l\'application : ' . getenv('APP_VERSION') . '</p>';
