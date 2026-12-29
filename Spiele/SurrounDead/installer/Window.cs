using System;
using System.Drawing;
using System.IO;
using System.Threading;
using System.Windows.Forms;

// Ein Fenster, ein Knopf. Farben wie im Koop-Menü des Spiels.
class Window : Form
{
    static readonly Color Back = Color.FromArgb(24, 23, 20), Box = Color.FromArgb(40, 39, 34), Soft = Color.FromArgb(190, 186, 172), Green = Color.FromArgb(94, 128, 52), Gray = Color.FromArgb(62, 60, 53);
    readonly Label title = new Label(), text = new Label();
    readonly FlatButton main = new FlatButton(Green), second = new FlatButton(Gray);
    readonly Runner busy = new Runner { Visible = false };
    Action onMain, onSecond;
    bool working;

    // Laufender Balken in den Farben des Fensters
    class Runner : Control
    {
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 15 };
        public Runner() { DoubleBuffered = true; BackColor = Gray; timer.Tick += (s, e) => Invalidate(); VisibleChanged += (s, e) => timer.Enabled = Visible; }
        protected override void OnPaint(PaintEventArgs e) { int w = Width / 4; using (var b = new SolidBrush(Green)) e.Graphics.FillRectangle(b, (int)(Environment.TickCount % 1600 / 1600.0 * (Width + w)) - w, 0, w, Height); }
    }

    class FlatButton : Button
    {
        public FlatButton(Color c) { FlatStyle = FlatStyle.Flat; FlatAppearance.BorderSize = 0; BackColor = c; FlatAppearance.MouseOverBackColor = ControlPaint.Light(c, 0.2f); FlatAppearance.MouseDownBackColor = ControlPaint.Dark(c, 0.05f); ForeColor = Color.White; Cursor = Cursors.Hand; }
        // Deutlicher Rahmen für die Bedienung per Tastatur
        protected override void OnPaint(PaintEventArgs e) { base.OnPaint(e); if (Focused && ShowFocusCues) using (var p = new Pen(Color.White, 2)) e.Graphics.DrawRectangle(p, 3, 3, Width - 7, Height - 7); }
    }

    public Window()
    {
        SuspendLayout();
        AutoScaleDimensions = new SizeF(96, 96); AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(600, 400); Text = "SurrounDead Koop"; BackColor = Back; ForeColor = Color.White; Font = new Font("Segoe UI", 11);
        FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        var head = new Label { Text = "SURROUNDEAD KOOP", Font = new Font("Segoe UI", 10, FontStyle.Bold), ForeColor = Color.FromArgb(160, 196, 104), Bounds = new Rectangle(40, 30, 520, 24) };
        title.Font = new Font("Segoe UI Semibold", 22); title.Bounds = new Rectangle(36, 54, 530, 50);
        var panel = new Panel { BackColor = Box, Bounds = new Rectangle(40, 116, 520, 176), Padding = new Padding(20, 16, 20, 16) };
        text.ForeColor = Soft; text.Dock = DockStyle.Fill;
        panel.Controls.Add(text);
        busy.Bounds = new Rectangle(40, 300, 520, 6);
        second.Bounds = new Rectangle(40, 326, 180, 46); main.Bounds = new Rectangle(340, 326, 220, 46); main.Font = new Font("Segoe UI Semibold", 12);
        main.Click += (s, e) => onMain(); second.Click += (s, e) => onSecond();
        Controls.AddRange(new Control[] { head, title, panel, busy, main, second });
        AcceptButton = main;
        ResumeLayout(false); PerformLayout();
        FormClosing += (s, e) => e.Cancel = working; // nicht mitten im Kopieren abbrechen
        Start();
    }

    void Page(string head, string body, string button, Action action, string other = null, Action otherAction = null)
    {
        title.Text = head; text.Text = body; onMain = action; onSecond = otherAction;
        main.Text = button; second.Text = other; main.Visible = button != null; second.Visible = other != null;
        if (button != null) main.Select();
    }

    void Start()
    {
        bool there;
        try { there = Open().Installed; }
        catch (Exception e) { Page("Das klappt noch nicht", e.Message, "Noch einmal", Start, "Schließen", Close); return; }
        if (there) Page("Koop ist schon installiert", "„Aktualisieren“ bringt Koop auf die Version aus diesem Installer.\n\nDeine Spielstände bleiben in jedem Fall, wie sie sind.", "Aktualisieren", Install, "Entfernen", Uninstall);
        else Page("Mit Freunden spielen", "Fügt SurrounDead den Menüpunkt „Co-op“ hinzu. Das Spiel selbst bleibt unverändert.\n\nJeder, der mitspielt, installiert Koop einmal auf seinem PC. Deine Spielstände bleiben, wie sie sind.", "Installieren", Install);
    }

    Setup Open() { return new Setup(Setup.FindGame(), s => { if (IsHandleCreated) BeginInvoke(new Action(() => text.Text = s)); }); }

    void Install()
    {
        Run("Wird installiert", s => { s.Install(); return null; }, x => Page("Fertig!", "1.  SurrounDead wie immer über Steam starten.\n2.  Im Hauptmenü auf „Co-op“ klicken. Das Spiel startet einmal neu.\n3.  Einer wählt „Host Game“, der andere „Join Friend“.\n\nIhr müsst Steam-Freunde sein und beide dieselbe Koop-Version haben.", "Schließen", Close));
    }
    void Uninstall()
    {
        Run("Wird entfernt", s => { var others = s.Uninstall(); return (others.Length > 0 ? "Der Mod-Lader UE4SS bleibt, weil andere Mods ihn brauchen: " + string.Join(", ", others) + "\n\n" : "") + (Directory.Exists(s.Backups) ? "Die Sicherungen deiner Spielstände liegen weiter hier:\n" + s.Backups : ""); },
            rest => Page("Koop ist entfernt", "Deine Spielstände sind unverändert.\n\n" + rest, "Schließen", Close));
    }

    void Run(string head, Func<Setup, string> work, Action<string> done)
    {
        Page(head, "Einen Moment ...", null, null); working = busy.Visible = true;
        new Thread(() =>
        {
            string result = null, error = null;
            try { result = work(Open()); } catch (Exception e) { error = e.Message; }
            BeginInvoke(new Action(() =>
            {
                working = busy.Visible = false;
                if (error == null) done(result); else Page("Das hat nicht geklappt", error, "Noch einmal", Start, "Schließen", Close);
            }));
        }) { IsBackground = true }.Start();
    }

    [STAThread]
    static int Main(string[] a)
    {
        // Für Tests: install|uninstall [Spielordner], ohne Fenster
        if (a.Length > 0)
        {
            try
            {
                var s = new Setup(a.Length > 1 ? a[1] : Setup.FindGame(), Console.WriteLine);
                if (a[0] == "install") s.Install(); else if (a[0] == "uninstall") Console.WriteLine(string.Join(", ", s.Uninstall())); else return 2;
                Console.WriteLine("Fertig."); return 0;
            }
            catch (Exception e) { Console.WriteLine("Fehler: " + e.Message); return 1; }
        }
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new Window());
        return 0;
    }
}
