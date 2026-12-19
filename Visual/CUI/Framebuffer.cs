using System;
using System.Text;

namespace SbbJrpg.Visual
{
    // A character grid, independent of PowerShell game objects and rules.
    public sealed class Framebuffer : IDisposable
    {
        private struct Cell
        {
            public char Glyph;
            public string Foreground;
            public string Background;
        }

        private Cell[,] cells;
        private string[] previousRows;
        private readonly string escape = "\u001b[";
        private bool active;
        public int Width { get; private set; }
        public int Height { get; private set; }

        public void Open()
        {
            if (active) return;
            active = true;
            Console.Write(escape + "?1049h" + escape + "?25l" + escape + "2J" + escape + "H");
        }

        public void Begin(int width, int height, string foreground, string background)
        {
            if (cells == null || Width != width || Height != height)
            {
                Width = width;
                Height = height;
                cells = new Cell[height, width];
                previousRows = new string[height];
                Console.Write(escape + "2J");
            }
            for (int row = 0; row < Height; row++)
                for (int column = 0; column < Width; column++)
                    cells[row, column] = new Cell { Glyph = ' ', Foreground = foreground, Background = background };
        }

        public void Write(int column, int row, string text, string foreground, string background)
        {
            if (row < 0 || row >= Height || text == null) return;
            for (int index = 0; index < text.Length; index++)
            {
                int position = column + index;
                if (position < 0 || position >= Width) continue;
                char glyph = text[index];
                if (char.IsControl(glyph)) glyph = ' ';
                cells[row, position] = new Cell { Glyph = glyph, Foreground = foreground, Background = background };
            }
        }

        public void Fill(int column, int row, int width, string foreground, string background)
        {
            if (width > 0) Write(column, row, new string(' ', width), foreground, background);
        }

        private string AnsiColour(string colour, bool background)
        {
            if (String.IsNullOrEmpty(colour) || colour.Length != 7 || colour[0] != '#')
                return escape + (background ? "49m" : "39m");
            int red = Convert.ToInt32(colour.Substring(1, 2), 16);
            int green = Convert.ToInt32(colour.Substring(3, 2), 16);
            int blue = Convert.ToInt32(colour.Substring(5, 2), 16);
            return escape + (background ? "48;2;" : "38;2;") + red + ";" + green + ";" + blue + "m";
        }

        public void Present()
        {
            var output = new StringBuilder();
            for (int row = 0; row < Height; row++)
            {
                var rendered = new StringBuilder();
                string foreground = null;
                string background = null;
                for (int column = 0; column < Width; column++)
                {
                    Cell cell = cells[row, column];
                    if (foreground != cell.Foreground)
                    {
                        foreground = cell.Foreground;
                        rendered.Append(AnsiColour(foreground, false));
                    }
                    if (background != cell.Background)
                    {
                        background = cell.Background;
                        rendered.Append(AnsiColour(background, true));
                    }
                    rendered.Append(cell.Glyph);
                }
                string currentRow = rendered.ToString();
                if (previousRows[row] == currentRow) continue;
                previousRows[row] = currentRow;
                output.Append(escape).Append(row + 1).Append(";1H").Append(escape).Append("0m").Append(currentRow);
            }
            if (output.Length > 0) Console.Write(output.Append(escape).Append("0m").ToString());
        }

        public void Dispose()
        {
            if (!active) return;
            active = false;
            Console.Write(escape + "0m" + escape + "?25h" + escape + "?1049l");
        }
    }
}
