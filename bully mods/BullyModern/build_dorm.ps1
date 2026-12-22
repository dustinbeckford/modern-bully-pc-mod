# Opens the seven rooms downstairs in the boys' dorm. Run by the installer; needs Bully Modloader (modloader_bully.asi).
# The rooms are in the game already (the model JO_Room06, furnished), but nothing stops a fall through their floors and
# walls, each door ends in a closed pocket a few steps in, and four triggers of the dorm's own script send Jimmy back to
# his bed when he gets that far. Built from YOUR game files, so no game file is shipped:
#   modloader\BullyModern\Stream\World.img\isc_dorm.col  - floors, walls and furniture as boxes; the pockets opened
#   modloader\BullyModern\DAT\Trigger.img\eventsBDorm.dat - the four triggers moved far under the floor
# -Remove takes both away again.
param([Parameter(Mandatory=$true)][string]$Game, [switch]$Remove)
$ErrorActionPreference = 'Stop'
$colOut = Join-Path $Game 'modloader\BullyModern\Stream\World.img\isc_dorm.col'
$trigOut = Join-Path $Game 'modloader\BullyModern\DAT\Trigger.img\eventsBDorm.dat'
if ($Remove) {
    foreach ($f in $colOut, $trigOut) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force } }
    return
}
foreach ($f in 'Stream\World.img', 'Stream\World.dir', 'DAT\Trigger.img', 'DAT\Trigger.dir') {
    if (-not (Test-Path -LiteralPath (Join-Path $Game $f))) { throw "$f not found in $Game" }
}
Add-Type -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Collections.Generic;
public static class BullyDorm {
    // an entry of an .img archive, by its name in the .dir (32 bytes each: sector, sectors, name)
    public static byte[] Read(string img, string dir, string name) {
        byte[] d = File.ReadAllBytes(dir);
        for (int i = 0; i + 32 <= d.Length; i += 32) {
            int end = i + 8; while (end < i + 32 && d[end] != 0) end++;
            if (!string.Equals(Encoding.ASCII.GetString(d, i + 8, end - i - 8), name, StringComparison.OrdinalIgnoreCase)) continue;
            long off = BitConverter.ToUInt32(d, i) * 2048L; int size = (int)BitConverter.ToUInt32(d, i + 4) * 2048;
            byte[] b = new byte[size];
            using (FileStream f = File.OpenRead(img)) { f.Seek(off, SeekOrigin.Begin); int got = 0; while (got < size) { int n = f.Read(b, got, size - got); if (n <= 0) break; got += n; } }
            return b;
        }
        throw new Exception(name + " not found");
    }
    const float FLOOR = 31.41f, CEIL = 35.36f, T = 0.25f;
    // the inside of each room (from JO_Room06's walls): x1, x2, y1, y2, and on which side the hallway is (1 = south of it, -1 = north)
    static readonly float[,] ROOMS = {
        {-525.7f, -515.5f, 321.16f, 329.3f, 1}, {-515.4f, -510.3f, 321.16f, 329.3f, 1}, {-494.9f, -489.4f, 321.16f, 329.3f, 1}, {-489.2f, -479.0f, 321.16f, 329.3f, 1},
        {-520.9f, -515.5f, 310.22f, 315.75f, -1}, {-515.4f, -505.2f, 307.59f, 315.75f, -1}, {-489.2f, -479.0f, 307.59f, 315.75f, -1} };
    // beds, wardrobes, dressers and desks: lowest and highest corner of each
    static readonly float[] FURNITURE = {
        -525.03f,322.16f,31.67f,-522.69f,323.91f,32.40f, -524.96f,326.30f,31.67f,-522.67f,328.12f,32.40f, -518.80f,326.16f,31.67f,-516.98f,328.45f,32.40f,
        -515.19f,321.10f,31.46f,-513.95f,324.58f,32.63f, -512.24f,326.41f,31.67f,-510.49f,328.71f,32.40f, -494.77f,328.31f,31.38f,-492.62f,329.21f,32.31f,
        -494.71f,321.33f,31.67f,-492.96f,323.62f,32.40f, -490.64f,325.52f,31.46f,-489.42f,329.00f,32.63f, -489.20f,328.36f,31.40f,-487.82f,328.97f,33.58f,
        -487.79f,326.38f,31.67f,-486.04f,328.68f,32.40f, -485.95f,321.08f,31.41f,-485.00f,321.75f,32.04f, -484.61f,328.03f,31.41f,-483.66f,328.70f,32.31f,
        -483.61f,321.15f,31.38f,-482.31f,321.84f,33.05f, -482.60f,326.38f,31.67f,-480.85f,328.68f,32.40f, -480.74f,326.32f,31.40f,-479.00f,328.97f,33.60f,
        -479.85f,324.40f,31.40f,-479.04f,325.08f,32.98f, -520.71f,310.86f,31.67f,-518.87f,313.14f,32.40f, -518.45f,310.31f,31.38f,-516.30f,311.20f,32.31f,
        -515.42f,307.58f,31.40f,-513.69f,310.23f,33.60f, -515.39f,311.47f,31.40f,-514.58f,312.15f,32.98f, -513.35f,308.29f,31.67f,-511.51f,310.58f,32.40f,
        -513.00f,315.02f,31.41f,-512.04f,315.70f,32.04f, -510.77f,307.85f,31.41f,-509.82f,308.52f,32.31f, -510.67f,315.01f,31.38f,-509.38f,315.70f,33.05f,
        -509.40f,308.19f,31.67f,-507.59f,310.58f,32.40f, -506.61f,307.58f,31.40f,-505.23f,308.19f,33.58f, -489.21f,307.58f,31.40f,-487.47f,310.23f,33.60f,
        -487.47f,307.69f,31.41f,-484.88f,310.44f,32.40f, -485.86f,312.93f,31.67f,-484.11f,315.23f,32.40f, -484.83f,307.79f,31.46f,-481.36f,308.99f,32.63f,
        -483.87f,315.08f,31.41f,-482.92f,315.75f,32.04f, -482.62f,312.84f,31.67f,-480.91f,315.14f,32.16f, -481.21f,307.74f,31.38f,-479.06f,308.64f,32.31f,
        -480.40f,315.07f,31.38f,-479.11f,315.76f,33.05f };
    static readonly float[] ROOM_AT = {-502.35f, 318.455f, 33.389f};   // where JO_Room06 stands (isc_dorm.ipb)
    static readonly float[] WALLS_AT = {-502.543f, 313.47f, 32.16f};  // NOGO_iscdormBOP, the walls
    const int ROOM_MODEL = 994, WALLS_MODEL = 1043;

    static void F(List<byte> o, float v) { o.AddRange(BitConverter.GetBytes(v)); }
    static void Box(List<float[]> boxes, List<int> mats, float x1, float y1, float z1, float x2, float y2, float z2, int m) { boxes.Add(new float[] {x1, y1, z1, x2, y2, z2}); mats.Add(m); }
    // JO_Room06 had no collision at all: now a floor, three walls (the hallway has its own) and the furniture, all boxes
    static byte[] Rooms(byte[] e) {
        List<float[]> boxes = new List<float[]>(); List<int> mats = new List<int>();
        for (int r = 0; r < ROOMS.GetLength(0); r++) {
            float x1 = ROOMS[r, 0], x2 = ROOMS[r, 1], y1 = ROOMS[r, 2], y2 = ROOMS[r, 3], low = FLOOR - 0.4f;
            Box(boxes, mats, x1, y1, low, x2, y2, FLOOR, 34);
            Box(boxes, mats, x1 - T, y1 - T, low, x1, y2 + T, CEIL, 13);
            Box(boxes, mats, x2, y1 - T, low, x2 + T, y2 + T, CEIL, 13);
            if (ROOMS[r, 4] > 0) Box(boxes, mats, x1 - T, y2, low, x2 + T, y2 + T, CEIL, 13);
            else Box(boxes, mats, x1 - T, y1 - T, low, x2 + T, y1, CEIL, 13);
        }
        for (int i = 0; i < FURNITURE.Length; i += 6) Box(boxes, mats, FURNITURE[i], FURNITURE[i + 1], FURNITURE[i + 2], FURNITURE[i + 3], FURNITURE[i + 4], FURNITURE[i + 5], 57);
        float[] lo = {1e9f, 1e9f, 1e9f}, hi = {-1e9f, -1e9f, -1e9f};
        foreach (float[] b in boxes) for (int j = 0; j < 3; j++) { lo[j] = Math.Min(lo[j], b[j] - ROOM_AT[j]); hi[j] = Math.Max(hi[j], b[j + 3] - ROOM_AT[j]); }
        float[] c = new float[3]; double r2 = 0;
        for (int j = 0; j < 3; j++) { c[j] = (lo[j] + hi[j]) / 2; r2 += (hi[j] - c[j]) * (hi[j] - c[j]); }
        List<byte> o = new List<byte>();
        for (int i = 8; i < 36; i++) o.Add(e[i]);                            // flags and the model number as they were
        F(o, c[0]); F(o, c[1]); F(o, c[2]); F(o, (float)Math.Sqrt(r2));
        F(o, lo[0]); F(o, lo[1]); F(o, lo[2]); F(o, 0); F(o, hi[0]); F(o, hi[1]); F(o, hi[2]); F(o, 0);
        for (int i = 84; i < 92; i++) o.Add(e[i]);
        o.AddRange(BitConverter.GetBytes(boxes.Count));
        for (int k = 0; k < boxes.Count; k++) {
            float[] b = boxes[k];
            F(o, b[0] - ROOM_AT[0]); F(o, b[1] - ROOM_AT[1]); F(o, b[2] - ROOM_AT[2]); F(o, 0);
            F(o, b[3] - ROOM_AT[0]); F(o, b[4] - ROOM_AT[1]); F(o, b[5] - ROOM_AT[2]); F(o, 0);
            o.AddRange(BitConverter.GetBytes(mats[k]));
        }
        for (int i = 0; i < 8; i++) o.Add(0);                                // no vertices, no faces
        List<byte> head = new List<byte>(Encoding.ASCII.GetBytes("COL3")); head.AddRange(BitConverter.GetBytes(o.Count)); head.AddRange(o);
        return head.ToArray();
    }
    static bool InRoom(double x, double y) {
        for (int r = 0; r < ROOMS.GetLength(0); r++) if (x > ROOMS[r, 0] + 0.3 && x < ROOMS[r, 1] - 0.3 && y > ROOMS[r, 2] + 0.3 && y < ROOMS[r, 3] - 0.3) return true;
        return false;
    }
    // the walls that close each door's pocket: every face of them becomes a copy of a lintel over the hallway, which is there anyway,
    // so the count of faces and the game's own search tree after them stay as they were
    static byte[] OpenPockets(byte[] e) {
        e = (byte[])e.Clone();
        int nb = BitConverter.ToInt32(e, 92); int q = 96 + 36 * nb;
        int nv = BitConverter.ToInt32(e, q); q += 4; int vp = q; q += 6 * nv; q += (4 - q % 4) % 4;
        int nf = BitConverter.ToInt32(e, q); q += 4; int fp = q;
        Func<int, int, double> V = (i, j) => BitConverter.ToInt16(e, vp + 6 * i + 2 * j) / 128.0 + WALLS_AT[j];
        int keep = -1;
        for (int f = 0; f < nf && keep < 0; f++) {
            int a = BitConverter.ToUInt16(e, fp + 8 * f), b = BitConverter.ToUInt16(e, fp + 8 * f + 2), c = BitConverter.ToUInt16(e, fp + 8 * f + 4);
            double za = V(a, 2), zb = V(b, 2), zc = V(c, 2), cy = (V(a, 1) + V(b, 1) + V(c, 1)) / 3;
            if (Math.Abs(za - zb) < 0.01 && Math.Abs(za - zc) < 0.01 && Math.Abs(za - 33.82) < 0.02 && cy > 316 && cy < 321) keep = f;
        }
        if (keep < 0) throw new Exception("no lintel found in the dorm's walls");
        int opened = 0;
        for (int f = 0; f < nf; f++) {
            int a = BitConverter.ToUInt16(e, fp + 8 * f), b = BitConverter.ToUInt16(e, fp + 8 * f + 2), c = BitConverter.ToUInt16(e, fp + 8 * f + 4);
            if (!InRoom((V(a, 0) + V(b, 0) + V(c, 0)) / 3, (V(a, 1) + V(b, 1) + V(c, 1)) / 3)) continue;
            Array.Copy(e, fp + 8 * keep, e, fp + 8 * f, 6);
            opened++;
        }
        if (opened != 52) throw new Exception("the dorm's walls are not as expected (" + opened + " faces in the rooms)");
        return e;
    }
    public static string Col(string game, string outFile) {
        byte[] src = Read(Path.Combine(game, @"Stream\World.img"), Path.Combine(game, @"Stream\World.dir"), "isc_dorm.col");
        List<byte> o = new List<byte>(); int p = 0, rooms = 0, walls = 0;
        while (p + 8 <= src.Length && Encoding.ASCII.GetString(src, p, 4) == "COL3") {
            int len = 8 + BitConverter.ToInt32(src, p + 4);
            byte[] e = new byte[len]; Array.Copy(src, p, e, 0, len);
            int model = BitConverter.ToInt32(e, 32);
            if (model == ROOM_MODEL) { if (len != 104) throw new Exception("JO_Room06 has collision already"); e = Rooms(e); rooms++; }
            else if (model == WALLS_MODEL) { e = OpenPockets(e); walls++; }
            o.AddRange(e); p += len;
        }
        if (rooms != 1 || walls != 1) throw new Exception("isc_dorm.col is not as expected");
        for (int i = p; i < src.Length; i++) if (src[i] != 0) throw new Exception("isc_dorm.col has more in it than expected");
        while (o.Count % 2048 != 0) o.Add(0);
        Directory.CreateDirectory(Path.GetDirectoryName(outFile));
        File.WriteAllBytes(outFile, o.ToArray());
        return "isc_dorm.col: " + o.Count + " bytes";
    }
    // the dorm's script (Bdorm) sends Jimmy back to his bed in DormDoorTrig1-4: they go far under the floor
    public static string Triggers(string game, string outFile) {
        byte[] raw = Read(Path.Combine(game, @"DAT\Trigger.img"), Path.Combine(game, @"DAT\Trigger.dir"), "eventsBDorm.dat");
        int n = raw.Length; while (n > 0 && raw[n - 1] == 0) n--;
        string t = Encoding.GetEncoding(28591).GetString(raw, 0, n);
        for (int k = 1; k <= 4; k++) {
            int a = t.IndexOf("\"DormDoorTrig" + k + "\"", StringComparison.Ordinal); if (a < 0) throw new Exception("DormDoorTrig" + k + " not found");
            int p = t.IndexOf("POSITION", a, StringComparison.Ordinal), e = t.IndexOf('\n', p);
            string end = t[e - 1] == '\r' ? "\r" : "";
            t = t.Substring(0, p) + "POSITION -502.000000, 318.000000, -500.000000" + end + t.Substring(e);
        }
        byte[] b = Encoding.GetEncoding(28591).GetBytes(t);
        byte[] o = new byte[(b.Length + 2047) / 2048 * 2048]; Array.Copy(b, o, b.Length);
        Directory.CreateDirectory(Path.GetDirectoryName(outFile));
        File.WriteAllBytes(outFile, o);
        return "eventsBDorm.dat: 4 triggers moved";
    }
}
'@
[BullyDorm]::Col($Game, $colOut)
[BullyDorm]::Triggers($Game, $trigOut)
