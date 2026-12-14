// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum HidError
{
    Ok((int)0),
    InvalidHandle((int)-1),
    InvalidArgument((int)-2),
    NotFound((int)-3),
    AccessDenied((int)-4),
    OpenFailed((int)-5),
    IoFailed((int)-6),
    Disconnected((int)-7),
    Unsupported((int)-8),
    Busy((int)-9),
    BufferTooSmall((int)-10),
    NotReady((int)-11),
    NoActivity((int)-100);

    private final int value;
    private HidError(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static HidError from(int v)
    {
        switch (v)
        {
            case 0:
                return HidError.Ok;
            case -1:
                return HidError.InvalidHandle;
            case -2:
                return HidError.InvalidArgument;
            case -3:
                return HidError.NotFound;
            case -4:
                return HidError.AccessDenied;
            case -5:
                return HidError.OpenFailed;
            case -6:
                return HidError.IoFailed;
            case -7:
                return HidError.Disconnected;
            case -8:
                return HidError.Unsupported;
            case -9:
                return HidError.Busy;
            case -10:
                return HidError.BufferTooSmall;
            case -11:
                return HidError.NotReady;
            case -100:
                return HidError.NoActivity;
            default:
                return null;
        }
    }
}