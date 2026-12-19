using System.Reflection;
using System.Runtime.Loader;

// Abhängigkeiten bleiben im Spielordner. Die PowerShell-Installation
// und die Suchpfade des aufrufenden Spiels werden nicht verändert.
public sealed class AlpenStart(string program, string native) : AssemblyLoadContext
{
    readonly AssemblyDependencyResolver resolver = new(program);

    protected override Assembly? Load(AssemblyName name)
    {
        var path = resolver.ResolveAssemblyToPath(name);
        return path == null ? null : LoadFromAssemblyPath(path);
    }
    protected override IntPtr LoadUnmanagedDll(string name)
    {
        var path = resolver.ResolveUnmanagedDllToPath(name);
        if (path != null) return LoadUnmanagedDllFromPath(path);
        foreach (string suffix in new[] { "", ".dll", ".so", ".dylib" })
        {
            path = Path.Combine(native, name + suffix);
            if (File.Exists(path)) return LoadUnmanagedDllFromPath(path);
        }
        return IntPtr.Zero;
    }
    public static void Run(string file, string nativeDir)
    {
        var ctx = new AlpenStart(Path.GetFullPath(file),Path.GetFullPath(nativeDir));
        using var scope = ctx.EnterContextualReflection();
        var app = ctx.LoadFromAssemblyPath(Path.GetFullPath(file));
        app.EntryPoint!.Invoke(null, new object[] { Array.Empty<string>() });
    }
}
