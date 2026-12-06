$root = $PSScriptRoot
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:5500/")
$listener.Start()

$url = "http://127.0.0.1:5500/smirnov-artur.github.io/demo/lustre-detailing/index.html"
Write-Output "Serving $root"
Write-Output $url
Start-Process $url

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        try {
            $relativePath = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath).TrimStart("/")
            if ([string]::IsNullOrWhiteSpace($relativePath)) {
                $relativePath = "index.html"
            }

            $file = [System.IO.Path]::GetFullPath((Join-Path $root $relativePath))
            if (-not $file.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase) -or
                -not (Test-Path -LiteralPath $file -PathType Leaf)) {
                $context.Response.StatusCode = 404
                $context.Response.Close()
                continue
            }

            $bytes = [System.IO.File]::ReadAllBytes($file)
            $extension = [System.IO.Path]::GetExtension($file).ToLowerInvariant()
            $contentTypes = @{
                ".html" = "text/html; charset=utf-8"
                ".js" = "application/javascript; charset=utf-8"
                ".mjs" = "application/javascript; charset=utf-8"
                ".css" = "text/css; charset=utf-8"
                ".json" = "application/json"
                ".png" = "image/png"
                ".jpg" = "image/jpeg"
                ".jpeg" = "image/jpeg"
                ".svg" = "image/svg+xml"
                ".glb" = "model/gltf-binary"
                ".wasm" = "application/wasm"
                ".woff2" = "font/woff2"
            }

            $context.Response.ContentType =
                if ($contentTypes.ContainsKey($extension)) { $contentTypes[$extension] }
                else { "application/octet-stream" }
            $context.Response.ContentLength64 = $bytes.Length
            if ($context.Request.HttpMethod -ne "HEAD") {
                $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            }
            $context.Response.Close()
        }
        catch {
            try { $context.Response.StatusCode = 404; $context.Response.Close() } catch {}
        }
    }
}
finally {
    $listener.Stop()
    $listener.Close()
}
