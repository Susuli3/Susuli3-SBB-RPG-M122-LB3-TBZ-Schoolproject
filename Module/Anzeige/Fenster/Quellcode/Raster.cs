using Avalonia;
using Avalonia.Controls;
using Avalonia.Media;
using Avalonia.Threading;
using System.Globalization;
using System.Text.RegularExpressions;

namespace Alpenfenster;

// Ein Zeichenfeld enthält zwei Pixel und bei Bedarf ein Schriftzeichen.
// Vollflächen und Pixel werden direkt gezeichnet, unabhängig von Font-Grenzen.
public sealed class Raster : Control
{
    readonly record struct Cell(char Glyph, uint Ink, uint Paper, bool Train);
    const uint White = 0xEAF0F7, Dark = 0x0D1622;
    static readonly Regex Csi = new(@"\x1b\[([?0-9;]*)([A-Za-z])",RegexOptions.Compiled);
    readonly Dictionary<uint, IBrush> brushes = new();
    readonly Dictionary<(char,uint),FormattedText> letters = new();
    readonly Typeface face = new(OperatingSystem.IsWindows() ? "Consolas" :
        OperatingSystem.IsMacOS() ? "Menlo" : "DejaVu Sans Mono");
    readonly List<Cell[]> lines = new();
    int x, y, columns, rows, top;
    uint fg = White, bg = Dark;
    bool stats, train, hasTrain;
    int phase;
    readonly DispatcherTimer motion = new();

    public Raster()
    {
        motion.Tick += (_, _) =>
        {
            phase = (phase + 1) % 28;
            if (phase <= 18 && TopLevel.GetTopLevel(this) is Window { WindowState: not WindowState.Minimized })
                InvalidateVisual();
        };
    }

    public void StopMotion() => motion.Stop();

    // Der Reflex läuft nur über die blauen Fenster der markierten Sprites.
    uint Glass(uint color, int column, bool sprite)
    {
        if (!sprite || color != 0x66D5F5 || !motion.IsEnabled) return color;
        int d = phase - (column % 16);
        return d == 1 ? 0xEDFFFFu : d is 0 or 2 ? 0xA2EEFFu : color;
    }
    double fontSize;

    void Clear()
    {
        x = y = top = 0;
        fg = White; bg = Dark;
        train = hasTrain = false;
        lines.Clear();
    }
    Cell[] Line()
    {
        while (lines.Count <= y) lines.Add(new Cell[columns]);
        return lines[y];
    }
    void Command(string values, char op)
    {
        if (values.StartsWith('?')) return;
        var p = values.Split(';').Select(s => int.TryParse(s, out var n) ? n : 0).ToArray();
        switch (op)
        {
            case 'H':
                y = Math.Clamp(p[0] - 1, 0, rows - 1);
                x = Math.Clamp(p.ElementAtOrDefault(1) - 1, 0, columns - 1);
                if (y == 0 && x == 0 && lines.Count > rows) Clear();
                break;
            case 'A': y = Math.Max(0, y - Math.Max(1,p[0])); break;
            case 'K': Array.Clear(Line(), p[0] == 2 ? 0 : x, p[0] == 2 ? columns : columns-x); break;
            case 'J':
                if (p[0] == 2) Clear();
                else if (lines.Count > y) lines.RemoveRange(y,lines.Count-y);
                break;
            case 'm':
                for (int i = 0; i < p.Length; i++)
                {
                    if (p[i] == 901) { train = hasTrain = true; }
                    else if (p[i] == 902) train = false;
                    else if (p[i] == 0) { fg=White; bg=Dark; }
                    else if (p[i] == 39) fg=White;
                    else if (p[i] == 49) bg=Dark;
                    else if ((p[i] == 38 || p[i] == 48) && i+4 < p.Length && p[i+1] == 2)
                    {
                        uint color = (uint)((p[i+2]<<16) | (p[i+3]<<8) | p[i+4]);
                        if (p[i] == 38) fg=color; else bg=color;
                        i+=4;
                    }
                }
                break;
        }
    }
    public void Write(string data, int width, int height, bool diagnostics, int speed)
    {
        if (columns != width || rows != height) { columns = width; rows = height; Clear(); }
        stats = diagnostics;
        for (int i=0; i<data.Length; i++)
        {
            char c=data[i];
            if (c=='\x1b')
            {
                var m=Csi.Match(data,i);
                if (m.Success && m.Index == i)
                {
                    Command(m.Groups[1].Value,m.Groups[2].Value[0]);
                    i += m.Length-1;
                }
                continue;
            }
            if (c=='\r') { x=0; continue; }
            if (c=='\n') { x=0; y++; continue; }
            if (char.IsControl(c)) continue;
            if (x>=columns) { x=0; y++; }
            Line()[x++] = new Cell(c,fg,bg,train);
        }
        if (speed > 0 && hasTrain)
        {
            var interval = TimeSpan.FromMilliseconds(Math.Clamp(13000 / speed, 85, 260));
            if (motion.Interval != interval) motion.Interval = interval;
            if (!motion.IsEnabled) motion.Start();
        }
        else StopMotion();
        top=Math.Max(0,lines.Count-rows);
        InvalidateVisual();
    }
    public bool Scroll(int direction)
    {
        if (lines.Count <= rows) return false;
        top=Math.Clamp(top+direction*(rows-2),0,lines.Count-rows);
        InvalidateVisual();
        return true;
    }
    IBrush Brush(uint rgb)
    {
        if (!brushes.TryGetValue(rgb,out var result))
            brushes[rgb]=result=new SolidColorBrush(Color.FromUInt32(0xFF000000 | rgb));
        return result;
    }
    FormattedText Text(string value,uint rgb,double size) => new(value,CultureInfo.InvariantCulture,
        FlowDirection.LeftToRight,face,size,Brush(rgb));

    public override void Render(DrawingContext dc)
    {
        base.Render(dc);
        if (rows<1 || columns<1) return;
        double w=Math.Min(Bounds.Width/columns,(Bounds.Height-(stats?20:0))/(2*rows));
        if (w<=0) return;
        double ox=(Bounds.Width-columns*w)/2, oy=(Bounds.Height-(stats?20:0)-2*rows*w)/2;
        if (fontSize!=w*1.6) { letters.Clear(); fontSize=w*1.6; }
        // Runden an gemeinsamen Kanten verhindert Haarlinien bei 125 % DPI.
        double scale=TopLevel.GetTopLevel(this)?.RenderScaling ?? 1;
        double Snap(double n) => Math.Round(n*scale)/scale;
        for(int row=0; row<rows && top+row<lines.Count; row++)
        {
            var line=lines[top+row];
            double y0=Snap(oy+2*row*w), y1=Snap(oy+(2*row+1)*w), y2=Snap(oy+(2*row+2)*w);
            for(int i=0;i<columns;i++)
            {
                var cell=line[i];
                char c=cell.Glyph;
                if(c==0) continue;
                double left=Snap(ox+i*w), right=Snap(ox+(i+1)*w);
                if(c is '▀' or '▄' or '█')
                {
                    dc.FillRectangle(Brush(Glass(c=='▄'?cell.Paper:cell.Ink,i,cell.Train)),new Rect(left,y0,right-left,y1-y0));
                    dc.FillRectangle(Brush(Glass(c=='▀'?cell.Paper:cell.Ink,i,cell.Train)),new Rect(left,y1,right-left,y2-y1));
                    continue;
                }
                if(cell.Paper!=Dark) dc.FillRectangle(Brush(cell.Paper),new Rect(left,y0,right-left,y2-y0));
                if(c==' ') continue;
                if(c is '─' or '═' or '│' or '║')
                {
                    bool vertical=c is '│' or '║';
                    int count=c is '═' or '║'?2:1;
                    for(int j=0;j<count;j++)
                    {
                        double offset=count==1?0:(j==0?-1:1)*w*.16;
                        var box=vertical ? new Rect((left+right)/2+offset-.6,y0,1.2,y2-y0)
                                         : new Rect(left,y1+offset-.6,right-left,1.2);
                        dc.FillRectangle(Brush(cell.Ink),box);
                    }
                    continue;
                }
                if(!letters.TryGetValue((c,cell.Ink),out var text))
                    letters[(c,cell.Ink)] = text = Text(c.ToString(),cell.Ink,fontSize);
                dc.DrawText(text,new Point((left+right-text.Width)/2,(y0+y2-text.Height)/2));
            }
        }
        if(stats) dc.DrawText(Text($"AVALONIA    {columns} × {rows}    {Bounds.Width:0} × {Bounds.Height:0} DIP    {scale:P0}",0x76CAD5,12),
            new Point(ox,Bounds.Height-18));
    }
}
