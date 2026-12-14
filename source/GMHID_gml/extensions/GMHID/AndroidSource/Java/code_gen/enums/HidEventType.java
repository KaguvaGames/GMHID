// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum HidEventType
{
    Opened((int)0),
    Input((int)1),
    Closed((int)2),
    Error((int)3),
    FeatureReport((int)4),
    DeviceAdded((int)5),
    DeviceRemoved((int)6);

    private final int value;
    private HidEventType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static HidEventType from(int v)
    {
        switch (v)
        {
            case 0:
                return HidEventType.Opened;
            case 1:
                return HidEventType.Input;
            case 2:
                return HidEventType.Closed;
            case 3:
                return HidEventType.Error;
            case 4:
                return HidEventType.FeatureReport;
            case 5:
                return HidEventType.DeviceAdded;
            case 6:
                return HidEventType.DeviceRemoved;
            default:
                return null;
        }
    }
}