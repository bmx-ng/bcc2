#ifndef BCC2_TEST_GDB_LOCAL_NAMES_H
#define BCC2_TEST_GDB_LOCAL_NAMES_H

#define gdbNativeMacro 77

typedef int GdbNativeNumber;

static inline int gdb_native_probe(GdbNativeNumber value)
{
    return gdbNativeMacro + value;
}

#endif
