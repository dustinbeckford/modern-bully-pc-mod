# Builds town_map.png (the picture behind the minimap and the map page) from the game's own Stream\World.img.
# Run by the installer, so no game art has to be shipped with the mod.
# The town is a square of 1600 units around the origin, cut into 20 x 20 tiles of 80 units (128 x 128 pixels, DXT1).
# The picture holds columns 8-19 and rows 2-19: x -160..800, y 640..-800.
param([Parameter(Mandatory=$true)][string]$Game, [Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference = 'Stop'
$base = Join-Path $Game 'Stream\World'
if (-not (Test-Path -LiteralPath "$base.img") -or -not (Test-Path -LiteralPath "$base.dir")) { throw "Stream\World.img not found in $Game" }
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Drawing; using System.Drawing.Imaging;
using System.Runtime.InteropServices; using System.Text.RegularExpressions;
public static class BullyTownMap {
    const int C0 = 8, R0 = 2, W = 12 * 128, H = 18 * 128;
    static int Find(byte[] b, int from) {              // size of the picture data (8192), then one face
        for (int i = Math.Max(from, 0); i + 8200 <= b.Length; i++)
            if (b[i] == 0 && b[i + 1] == 0x20 && b[i + 2] == 0 && b[i + 3] == 0 && b[i + 4] == 1 && b[i + 5] == 0 && b[i + 6] == 0 && b[i + 7] == 0) return i;
        return -1;
    }
    static int Rgb(int r, int g, int b) { return unchecked((int)0xFF000000) | r << 16 | g << 8 | b; }
    static void Tile(byte[] b, int p, int[] px, int ox, int oy) {
        int[] r = new int[4], g = new int[4], l = new int[4];
        for (int i = 0; i < 1024; i++, p += 8) {
            int c0 = b[p] | b[p + 1] << 8, c1 = b[p + 2] | b[p + 3] << 8;
            r[0] = (c0 >> 11) * 255 / 31; g[0] = (c0 >> 5 & 63) * 255 / 63; l[0] = (c0 & 31) * 255 / 31;
            r[1] = (c1 >> 11) * 255 / 31; g[1] = (c1 >> 5 & 63) * 255 / 63; l[1] = (c1 & 31) * 255 / 31;
            if (c0 > c1) {
                r[2] = (2 * r[0] + r[1]) / 3; g[2] = (2 * g[0] + g[1]) / 3; l[2] = (2 * l[0] + l[1]) / 3;
                r[3] = (r[0] + 2 * r[1]) / 3; g[3] = (g[0] + 2 * g[1]) / 3; l[3] = (l[0] + 2 * l[1]) / 3;
            } else {
                r[2] = (r[0] + r[1]) / 2; g[2] = (g[0] + g[1]) / 2; l[2] = (l[0] + l[1]) / 2;
                r[3] = g[3] = l[3] = 0;
            }
            uint bits = BitConverter.ToUInt32(b, p + 4);
            int bx = ox + i % 32 * 4, by = oy + i / 32 * 4;
            for (int k = 0; k < 16; k++) { int q = (int)(bits >> 2 * k & 3); px[(by + k / 4) * W + bx + k % 4] = Rgb(r[q], g[q], l[q]); }
        }
    }
    public static int Build(string world, string outFile) {
        byte[] dir = File.ReadAllBytes(world + ".dir");
        int[] px = new int[W * H];
        for (int i = 0; i < px.Length; i++) px[i] = Rgb(16, 105, 16);
        int tiles = 0;
        using (FileStream img = File.OpenRead(world + ".img"))
            for (int k = 0; k + 32 <= dir.Length; k += 32) {
                string name = Encoding.ASCII.GetString(dir, k + 8, 24); int z = name.IndexOf('\0'); if (z >= 0) name = name.Substring(0, z);
                if (!Regex.IsMatch(name, @"^EXTradar\d+\.nft$", RegexOptions.IgnoreCase)) continue;
                long off = BitConverter.ToUInt32(dir, k) * 2048L; int size = (int)BitConverter.ToUInt32(dir, k + 4) * 2048;
                if (size > 1 << 20) continue;
                byte[] b = new byte[size]; img.Position = off; int got = 0, n;
                while (got < size && (n = img.Read(b, got, size - got)) > 0) got += n;
                // two pictures per file, in the order of their names; all-water tiles are tiny and left out
                MatchCollection names = Regex.Matches(Encoding.ASCII.GetString(b, 0, Math.Min(1200, size)), @"(?<!\w)radar(\d+)\.tga");
                for (int p = Find(b, 0); p >= 0; p = Find(b, p + 8200)) {
                    int which = p < 500 ? 0 : 1; if (which >= names.Count) break;
                    int t = int.Parse(names[which].Groups[1].Value), c = t % 20 - C0, r = t / 20 - R0;
                    if (c >= 0 && c < 12 && r >= 0 && r < 18) { Tile(b, p + 8, px, c * 128, r * 128); tiles++; }
                }
            }
        if (tiles < 100) throw new Exception("the town map was not found in World.img (unexpected version)");
        using (Bitmap bmp = new Bitmap(W, H, PixelFormat.Format32bppArgb)) {
            BitmapData d = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
            Marshal.Copy(px, 0, d.Scan0, px.Length); bmp.UnlockBits(d); bmp.Save(outFile, ImageFormat.Png);
        }
        return tiles;
    }
}
'@
$n = [BullyTownMap]::Build($base, $Out)
Write-Output ("Town map: {0} tiles" -f $n)
