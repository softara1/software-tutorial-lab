using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Threading;
using System.Runtime.InteropServices;
using System.Windows.Forms;

class Stub : Form
{
    static string[] Phrases = new string[] {
        "أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه",
        "سبحان الله وبحمده، سبحان الله العظيم",
        "لا حول ولا قوة إلا بالله العلي العظيم",
        "اللهم صلّ وسلّم على نبينا محمد",
        "أستغفر الله وأتوب إليه",
        "لا إله إلا الله وحده لا شريك له"
    };
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    static Icon keepS, keepB;
    static void SetIcons(int pid, string ico)
    {
        try
        {
            keepS = new Icon(ico, 16, 16); keepB = new Icon(ico, 32, 32); Icon small = keepS, big = keepB;
            for (int t = 0; t < 120; t++)
            {
                bool done = false;
                EnumWindows(delegate(IntPtr h, IntPtr l)
                {
                    uint p; GetWindowThreadProcessId(h, out p);
                    if (p == (uint)pid && IsWindowVisible(h) && GetWindowTextLength(h) > 0)
                    {
                        SendMessage(h, 0x80, (IntPtr)0, small.Handle);
                        SendMessage(h, 0x80, (IntPtr)1, big.Handle);
                        done = true;
                    }
                    return true;
                }, IntPtr.Zero);
                if (done) { Thread.Sleep(1500); t = 120 - 3; }
                Thread.Sleep(500);
            }
        }
        catch { }
    }
    Label lblTitle, lblPhrase, lblStatus, lblFoot;
    ProgressBar bar;
    System.Windows.Forms.Timer tm = new System.Windows.Forms.Timer();
    int idx = 0;
    volatile bool aborted = false;
    Process zp;
    string temp;

    Stub()
    {
        Text = "برامج سوفتارا الأساسية";
        ClientSize = new Size(520, 230);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        RightToLeft = RightToLeft.Yes;
        RightToLeftLayout = true;
        BackColor = Color.FromArgb(238, 243, 251);
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
        Font f = new Font("Tahoma", 10f);
        lblTitle = new Label();
        lblTitle.Text = "أستغفر الله العظيم وأتوب إليه";
        lblTitle.Font = new Font("Tahoma", 17f, FontStyle.Bold);
        lblTitle.ForeColor = Color.FromArgb(31, 95, 168);
        lblTitle.SetBounds(10, 14, 500, 40); lblTitle.TextAlign = ContentAlignment.MiddleCenter;
        lblPhrase = new Label();
        lblPhrase.Text = Phrases[0]; lblPhrase.Font = new Font("Tahoma", 11f);
        lblPhrase.ForeColor = Color.FromArgb(16, 38, 77);
        lblPhrase.SetBounds(10, 62, 500, 30); lblPhrase.TextAlign = ContentAlignment.MiddleCenter;
        bar = new ProgressBar();
        bar.SetBounds(30, 108, 460, 22); bar.Minimum = 0; bar.Maximum = 100;
        lblStatus = new Label();
        lblStatus.Text = "جارٍ تجهيز برامج سوفتارا… 0%"; lblStatus.Font = f;
        lblStatus.ForeColor = Color.FromArgb(90, 107, 134);
        lblStatus.SetBounds(10, 140, 500, 26); lblStatus.TextAlign = ContentAlignment.MiddleCenter;
        lblFoot = new Label();
        lblFoot.Text = "فريق سوفتارا · softara.yoo7.com"; lblFoot.Font = new Font("Tahoma", 9f);
        lblFoot.ForeColor = Color.FromArgb(31, 95, 168);
        lblFoot.SetBounds(10, 190, 500, 24); lblFoot.TextAlign = ContentAlignment.MiddleCenter;
        Controls.AddRange(new Control[] { lblTitle, lblPhrase, bar, lblStatus, lblFoot });
        tm.Interval = 3200;
        tm.Tick += delegate { idx = (idx + 1) % Phrases.Length; lblPhrase.Text = Phrases[idx]; };
        tm.Start();
        Shown += delegate { Thread t = new Thread(Work); t.IsBackground = true; t.Start(); };
        FormClosing += delegate { aborted = true; try { if (zp != null && !zp.HasExited) zp.Kill(); } catch { } };
    }

    void SetPct(int p)
    {
        try { BeginInvoke((MethodInvoker)delegate { bar.Value = Math.Max(0, Math.Min(100, p)); lblStatus.Text = "جارٍ تجهيز برامج سوفتارا… " + p + "%"; }); } catch { }
    }

    void Work()
    {
        try
        {
            string exe = Application.ExecutablePath;
            temp = Path.Combine(Path.GetTempPath(), "SoftaraEss_" + Guid.NewGuid().ToString("N").Substring(0, 8));
            Directory.CreateDirectory(temp);
            long l7, la;
            using (FileStream fs = File.OpenRead(exe))
            {
                fs.Seek(-20, SeekOrigin.End);
                byte[] ft = new byte[20]; fs.Read(ft, 0, 20);
                l7 = BitConverter.ToInt64(ft, 0); la = BitConverter.ToInt64(ft, 8);
                long start = fs.Length - 20 - l7 - la;
                string z7 = Path.Combine(temp, "7zr.exe"), arc = Path.Combine(temp, "a.7z");
                Copy(fs, start, l7, z7); Copy(fs, start + l7, la, arc);
            }
            ProcessStartInfo psi = new ProcessStartInfo(Path.Combine(temp, "7zr.exe"),
                "x -y -bsp1 -bso0 -o\"" + Path.Combine(temp, "app") + "\" \"" + Path.Combine(temp, "a.7z") + "\"");
            psi.UseShellExecute = false; psi.CreateNoWindow = true; psi.RedirectStandardOutput = true;
            zp = Process.Start(psi);
            StringBuilder sb = new StringBuilder(); int c; int last = -1;
            while ((c = zp.StandardOutput.Read()) >= 0)
            {
                if (c == '\r' || c == '\n')
                {
                    string s = sb.ToString().Trim(); sb.Length = 0;
                    int pc = s.IndexOf('%');
                    if (pc > 0) { int v; if (int.TryParse(s.Substring(0, pc).Trim(), out v) && v != last) { last = v; SetPct(v); } }
                }
                else sb.Append((char)c);
            }
            zp.WaitForExit();
            if (aborted) return;
            if (zp.ExitCode != 0) throw new Exception("extract failed " + zp.ExitCode);
            try { File.Delete(Path.Combine(temp, "a.7z")); } catch { }
            string hta = Path.Combine(Path.Combine(temp, "app"), "Start.hta");
            string sys = Environment.GetFolderPath(Environment.SpecialFolder.System);
            string mshta = Path.Combine(sys, "mshta.exe");
            ProcessStartInfo hp = new ProcessStartInfo(mshta, "\"" + hta + "\"");
            hp.UseShellExecute = false;
            Process hproc = Process.Start(hp);
            string icoPath = Path.Combine(Path.Combine(temp, "app"), "Softara.ico");
            Thread ti = new Thread(delegate() { SetIcons(hproc.Id, icoPath); }); ti.IsBackground = true; ti.Start();
            BeginInvoke((MethodInvoker)delegate { Hide(); });
            hproc.WaitForExit();
        }
        catch (Exception ex)
        {
            try { MessageBox.Show("تعذر تجهيز الملفات: " + ex.Message, "سوفتارا", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.RtlReading | MessageBoxOptions.RightAlign); } catch { }
        }
        finally
        {
            for (int i = 0; i < 6; i++)
            {
                try { if (temp != null && Directory.Exists(temp)) Directory.Delete(temp, true); break; } catch { Thread.Sleep(1500); }
            }
            try { BeginInvoke((MethodInvoker)delegate { Application.Exit(); }); } catch { Environment.Exit(0); }
        }
    }

    static void Copy(FileStream fs, long off, long len, string dest)
    {
        fs.Seek(off, SeekOrigin.Begin);
        using (FileStream o = File.Create(dest))
        {
            byte[] buf = new byte[1 << 20]; long left = len;
            while (left > 0) { int n = fs.Read(buf, 0, (int)Math.Min(buf.Length, left)); if (n <= 0) break; o.Write(buf, 0, n); left -= n; }
        }
    }

    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.Run(new Stub());
    }
}
