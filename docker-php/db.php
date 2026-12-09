<?php
echo '<meta charset="utf-8"><h1>Test de la base de données</h1>';
try {
    $db = new PDO('mysql:host=' . getenv('DB_HOST') . ';dbname=' . getenv('DB_NAME'), getenv('DB_USER'), getenv('DB_PASS'));
    echo '<p style="color:green">Connexion réussie à ' . htmlspecialchars(getenv('DB_HOST')) . ' (MySQL ' . $db->query('SELECT VERSION()')->fetchColumn() . ')</p>';
} catch (PDOException $e) {
    echo '<p style="color:red">Échec de la connexion : ' . htmlspecialchars($e->getMessage()) . '</p>';
}
