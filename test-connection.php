<?php
// Open http://localhost/msu-iorg/test-connection.php to check the connection.
// Delete this file once it works.
require __DIR__ . '/db.php';
$pdo = db();

$version = $pdo->query('SELECT version()')->fetchColumn();
$stmt = $pdo->prepare('SELECT category_name FROM categories ORDER BY category_id');
$stmt->execute();

echo "<p>Connected: " . htmlspecialchars($version) . "</p><ul>";
foreach ($stmt as $row) {
    echo '<li>' . htmlspecialchars($row['category_name']) . '</li>';
}
echo '</ul>';
