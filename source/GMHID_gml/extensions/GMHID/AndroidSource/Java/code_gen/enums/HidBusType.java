// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum HidBusType
{
    Unknown((int)0),
    Usb((int)1),
    Bluetooth((int)2),
    I2c((int)3),
    Spi((int)4),
    Virtual((int)5);

    private final int value;
    private HidBusType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static HidBusType from(int v)
    {
        switch (v)
        {
            case 0:
                return HidBusType.Unknown;
            case 1:
                return HidBusType.Usb;
            case 2:
                return HidBusType.Bluetooth;
            case 3:
                return HidBusType.I2c;
            case 4:
                return HidBusType.Spi;
            case 5:
                return HidBusType.Virtual;
            default:
                return null;
        }
    }
}