import ctypes as c, ctypes.util as u
X=c.CDLL(u.find_library('X11')); X.XOpenDisplay.restype=c.c_void_p
d=X.XOpenDisplay(None); W=c.c_ulong
X.XDefaultRootWindow.restype=W; X.XDefaultRootWindow.argtypes=[c.c_void_p]
X.XQueryTree.argtypes=[c.c_void_p,W,c.POINTER(W),c.POINTER(W),c.POINTER(c.POINTER(W)),c.POINTER(c.c_uint)]
X.XFetchName.argtypes=[c.c_void_p,W,c.POINTER(c.c_char_p)]
X.XGetGeometry.argtypes=[c.c_void_p,W,c.POINTER(W)]+[c.POINTER(c.c_int)]*2+[c.POINTER(c.c_uint)]*4
def go(w):
    n=c.c_char_p(); X.XFetchName(d,w,c.byref(n))
    r=W();x=c.c_int();y=c.c_int();a=[c.c_uint() for _ in range(4)]
    X.XGetGeometry(d,w,c.byref(r),c.byref(x),c.byref(y),*[c.byref(i) for i in a])
    t=(n.value or b'').decode(errors='replace')
    if any(k in t.lower() for k in ('vodka','gta','grand theft','scarlett')) and a[0].value>300: print(hex(w),a[0].value,a[1].value,t)
    p=W();k=c.POINTER(W)();m=c.c_uint()
    if X.XQueryTree(d,w,c.byref(r),c.byref(p),c.byref(k),c.byref(m)):
        for i in range(m.value): go(k[i])
go(X.XDefaultRootWindow(d))
