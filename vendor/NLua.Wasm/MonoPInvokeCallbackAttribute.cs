using System;

namespace NLua
{
    /// <summary>
    /// Matched by name by Mono WASM's ManagedToNativeGenerator so all NLua reverse-P/Invoke
    /// callbacks invoked from native liblua54.a receive wasm_native_to_interp trampolines.
    /// </summary>
    [AttributeUsage(AttributeTargets.Method)]
    internal sealed class MonoPInvokeCallbackAttribute : Attribute
    {
        public MonoPInvokeCallbackAttribute(Type type) { }
    }
}
