<?php
// db.php - MSU iOrg database connection (PHP on localhost -> Supabase PostgreSQL)
// Usage in any page:  require __DIR__ . '/db.php';  $pdo = db();

function load_env(string $path): void {
    if (!is_file($path)) {
        die('Missing .env file. Copy .env.example to .env and fill it in.');
    }
    foreach (file($path, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
        if (str_starts_with(trim($line), '#') || !str_contains($line, '=')) continue;
        [$key, $value] = array_map('trim', explode('=', $line, 2));
        $_ENV[$key] = $value;
    }
}

function db(): PDO {
    static $pdo = null;
    if ($pdo !== null) return $pdo;

    load_env(__DIR__ . '/.env');

    $dsn = sprintf(
        'pgsql:host=%s;port=%s;dbname=%s;sslmode=%s',
        $_ENV['DB_HOST'], $_ENV['DB_PORT'], $_ENV['DB_NAME'], $_ENV['DB_SSLMODE'] ?? 'require'
    );

    try {
        $pdo = new PDO($dsn, $_ENV['DB_USER'], $_ENV['DB_PASS'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            // Supabase's Session pooler (port 5432) supports real prepared
            // statements, so emulation stays off.
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
        $pdo->exec("SET TIME ZONE 'Asia/Manila'");
    } catch (PDOException $e) {
        error_log('DB connection failed: ' . $e->getMessage());   // NFR-004.4: log details
        http_response_code(500);
        die('Cannot connect to the database. Please try again later.'); // friendly message
    }
    return $pdo;
}
