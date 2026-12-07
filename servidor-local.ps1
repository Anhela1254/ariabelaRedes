$ErrorActionPreference = 'Stop'
$port = 8765
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try {
    $listener.Start()
} catch {
    Write-Host 'No se pudo iniciar el servidor local. Cierra otras ventanas del juego e intenta de nuevo.' -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}
Write-Host 'ARIABELA MUSIC MAZE' -ForegroundColor Magenta
Write-Host "Juego disponible en http://localhost:$port/"
Write-Host 'Deja esta ventana abierta mientras juegas. Para salir, pulsa Ctrl+C.'
try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        try {
            $relative = [uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
            if ([string]::IsNullOrEmpty($relative)) { $relative = 'index.html' }
            $full = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $relative.Replace('/', [IO.Path]::DirectorySeparatorChar)))
            if (-not $full.StartsWith([IO.Path]::GetFullPath($root + [IO.Path]::DirectorySeparatorChar), [StringComparison]::OrdinalIgnoreCase)) {
                $ctx.Response.StatusCode = 403
            } elseif (-not [IO.File]::Exists($full)) {
                $ctx.Response.StatusCode = 404
            } else {
                $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
                $types = @{ '.html'='text/html; charset=utf-8'; '.js'='application/javascript; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.webp'='image/webp'; '.png'='image/png'; '.jpg'='image/jpeg'; '.txt'='text/plain; charset=utf-8' }
                if ($types.ContainsKey($ext)) { $ctx.Response.ContentType = $types[$ext] }
                else { $ctx.Response.ContentType = 'application/octet-stream' }
                $ctx.Response.Headers.Add('Cache-Control','no-cache')
                $bytes = [IO.File]::ReadAllBytes($full)
                $ctx.Response.ContentLength64 = $bytes.Length
                $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            }
        } catch {
            try { $ctx.Response.StatusCode = 500 } catch { }
        } finally {
            $ctx.Response.Close()
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
}
