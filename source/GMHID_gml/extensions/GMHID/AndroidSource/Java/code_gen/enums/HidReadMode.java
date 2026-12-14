// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum HidReadMode
{
    Events((int)0),
    Queue((int)1);

    private final int value;
    private HidReadMode(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static HidReadMode from(int v)
    {
        switch (v)
        {
            case 0:
                return HidReadMode.Events;
            case 1:
                return HidReadMode.Queue;
            default:
                return null;
        }
    }
}