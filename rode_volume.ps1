Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

[Guid("5CDF2C82-841E-4546-9722-0CF74078229A")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IAudioEndpointVolume {
    int f1(); int f2(); int f3();
    int SetMasterVolumeLevel(float fLevelDB, Guid pguidEventContext);
    int SetMasterVolumeLevelScalar(float fLevel, Guid pguidEventContext);
    int GetMasterVolumeLevel(out float pfLevelDB);
    int GetMasterVolumeLevelScalar(out float pfLevel);
    int f8(); int f9(); int f10(); int f11();
    int SetMute(bool bMute, Guid pguidEventContext);
    int GetMute(out bool pbMute);
}

[Guid("D666063F-1587-4E43-81F1-B948E807363F")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDevice {
    int Activate(
        [MarshalAs(UnmanagedType.LPStruct)] Guid iid,
        int dwClsCtx,
        IntPtr pActivationParams,
        [MarshalAs(UnmanagedType.IUnknown)] out object ppInterface);
    int OpenPropertyStore(int stgmAccess, out IntPtr ppProperties);
    int GetId([MarshalAs(UnmanagedType.LPWStr)] out string ppstrId);
    int GetState(out int pdwState);
}

[Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceCollection {
    int GetCount(out uint pcDevices);
    int Item(uint nDevice, out IMMDevice ppDevice);
}

[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IMMDeviceEnumerator {
    int EnumAudioEndpoints(int dataFlow, int dwStateMask, out IMMDeviceCollection ppDevices);
    int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice ppEndpoint);
    int GetDevice([MarshalAs(UnmanagedType.LPWStr)] string pwstrId, out IMMDevice ppDevice);
    int RegisterEndpointNotificationCallback(IntPtr pClient);
    int UnregisterEndpointNotificationCallback(IntPtr pClient);
}

[ComImport]
[Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
[ClassInterface(ClassInterfaceType.None)]
public class MMDeviceEnumeratorCls {}

public static class RodeAudio {
    static IMMDevice FindRode() {
        var enumerator = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCls());
        IMMDeviceCollection col;
        enumerator.EnumAudioEndpoints(1, 1, out col);
        uint count; col.GetCount(out count);
        for (uint i = 0; i < count; i++) {
            IMMDevice dev; col.Item(i, out dev);
            string id; dev.GetId(out id);
            if (id.Contains("NT-USB")) return dev;
        }
        IMMDevice def;
        enumerator.GetDefaultAudioEndpoint(1, 0, out def);
        return def;
    }
    public static float GetVolume() {
        try {
            var dev = FindRode();
            object volObj;
            dev.Activate(new Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), 23, IntPtr.Zero, out volObj);
            float level; ((IAudioEndpointVolume)volObj).GetMasterVolumeLevelScalar(out level);
            return level;
        } catch { return 0.72f; }
    }
    public static void SetVolume(float level) {
        try {
            var dev = FindRode();
            object volObj;
            dev.Activate(new Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), 23, IntPtr.Zero, out volObj);
            ((IAudioEndpointVolume)volObj).SetMasterVolumeLevelScalar(level, Guid.Empty);
        } catch {}
    }
}

public class DragHelper {
    [DllImport("user32.dll")]
    public static extern bool ReleaseCapture();
    [DllImport("user32.dll")]
    public static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);
    public const int WM_NCLBUTTONDOWN = 0xA1;
    public const int HT_CAPTION = 0x2;
}
"@

$currentVol = [RodeAudio]::GetVolume()

# Layout:
# Row 1 (y=3):  [mic icon] [RODE NT-USB]  [gear] [x]
# Row 2 (y=28): [slider 90px] [75%]

$formW = 125
$formH = 60
$screenW = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Width
$screenH = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height
$formX = $screenW - $formW - 4
$formY = $screenH - $formH - 86

$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size($formW, $formH)
$form.Location = New-Object System.Drawing.Point($formX, $formY)
$form.FormBorderStyle = "None"
$form.TopMost = $true
$form.BackColor = [System.Drawing.Color]::FromArgb(248, 248, 248)
$form.ShowInTaskbar = $false

$dragHandler = {
    [DragHelper]::ReleaseCapture()
    [DragHelper]::SendMessage($form.Handle, [DragHelper]::WM_NCLBUTTONDOWN, [DragHelper]::HT_CAPTION, 0)
}
$form.Add_MouseDown($dragHandler)

# Mic icon
$iconLabel = New-Object System.Windows.Forms.Label
$iconLabel.Text = [char]0x1F3A4
$iconLabel.Font = New-Object System.Drawing.Font("Segoe UI Emoji", 11)
$iconLabel.AutoSize = $true
$iconLabel.Location = New-Object System.Drawing.Point(2, 2)
$iconLabel.BackColor = [System.Drawing.Color]::Transparent
$iconLabel.Add_MouseDown($dragHandler)
$form.Controls.Add($iconLabel)

# Title
$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = "RODE NT-USB"
$titleLabel.ForeColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 6, [System.Drawing.FontStyle]::Bold)
$titleLabel.AutoSize = $true
$titleLabel.Location = New-Object System.Drawing.Point(30, 6)
$titleLabel.BackColor = [System.Drawing.Color]::Transparent
$titleLabel.Add_MouseDown($dragHandler)
$form.Controls.Add($titleLabel)

# Gear button
$gearBtn = New-Object System.Windows.Forms.Label
$gearBtn.Text = [char]0x2699
$gearBtn.Font = New-Object System.Drawing.Font("Segoe UI Symbol", 8)
$gearBtn.ForeColor = [System.Drawing.Color]::FromArgb(130, 130, 130)
$gearBtn.AutoSize = $true
$gearBtn.Location = New-Object System.Drawing.Point(95, 3)
$gearBtn.BackColor = [System.Drawing.Color]::Transparent
$gearBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
$gearBtn.Add_Click({ Start-Process "ms-settings:sound" })
$form.Controls.Add($gearBtn)

# X button
$closeBtn = New-Object System.Windows.Forms.Label
$closeBtn.Text = "x"
$closeBtn.ForeColor = [System.Drawing.Color]::FromArgb(140, 140, 140)
$closeBtn.Font = New-Object System.Drawing.Font("Segoe UI", 7)
$closeBtn.AutoSize = $true
$closeBtn.Location = New-Object System.Drawing.Point(113, 3)
$closeBtn.BackColor = [System.Drawing.Color]::Transparent
$closeBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
$closeBtn.Add_Click({ $form.Close() })
$form.Controls.Add($closeBtn)

# Slider (90px wide, leaving room for % on right)
$slider = New-Object System.Windows.Forms.TrackBar
$slider.Minimum = 0
$slider.Maximum = 100
$slider.Value = [int]($currentVol * 100)
$slider.TickStyle = "None"
$slider.LargeChange = 5
$slider.Size = New-Object System.Drawing.Size(90, 28)
$slider.Location = New-Object System.Drawing.Point(0, 28)
$slider.BackColor = [System.Drawing.Color]::FromArgb(248, 248, 248)
$form.Controls.Add($slider)

# % label to the right of slider
$valLabel = New-Object System.Windows.Forms.Label
$valLabel.Text = "$([int]($currentVol * 100))%"
$valLabel.ForeColor = [System.Drawing.Color]::FromArgb(60, 60, 60)
$valLabel.Font = New-Object System.Drawing.Font("Segoe UI", 7)
$valLabel.Size = New-Object System.Drawing.Size(32, 28)
$valLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$valLabel.Location = New-Object System.Drawing.Point(91, 30)
$valLabel.BackColor = [System.Drawing.Color]::Transparent
$form.Controls.Add($valLabel)

$slider.Add_ValueChanged({
    [RodeAudio]::SetVolume($slider.Value / 100.0)
    $valLabel.Text = "$($slider.Value)%"
})

$form.KeyPreview = $true
$form.Add_KeyDown({ if ($_.KeyCode -eq "Escape") { $form.Close() } })

$form.ShowDialog()
