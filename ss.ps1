# ==================== CONFIGURATION ====================
$Port = 8080
# =======================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Net

# HTTP Listener эхлүүлэх
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:$Port/")
$listener.Start()
Write-Host "Listening on port $Port..."

while ($true) {
    try {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        if ($request.Url.AbsolutePath -eq "/stream") {
            $response.ContentType = "multipart/x-mixed-replace; boundary=frame"
            $response.SendChunked = $true
            $output = $response.OutputStream

            while ($true) {
                # Дэлгэц авах
                $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
                $bitmap = New-Object System.Drawing.Bitmap $bounds.Width, $bounds.Height
                $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
                $graphics.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
                
                # JPEG болгох
                $ms = New-Object System.IO.MemoryStream
                $bitmap.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg)
                $jpegBytes = $ms.ToArray()
                $ms.Dispose()
                $graphics.Dispose()
                $bitmap.Dispose()

                # HTTP Multipart илгээх
                $header = [System.Text.Encoding]::ASCII.GetBytes("--frame`r`nContent-Type: image/jpeg`r`nContent-Length: $($jpegBytes.Length)`r`n`r`n")
                $output.Write($header, 0, $header.Length)
                $output.Write($jpegBytes, 0, $jpegBytes.Length)
                $output.Write([System.Text.Encoding]::ASCII.GetBytes("`r`n"), 0, 2)
                $output.Flush()

                Start-Sleep -Milliseconds 100
            }
        } else {
            $response.StatusCode = 404
            $response.Close()
        }
    } catch {
        Start-Sleep -Seconds 1
    }
}