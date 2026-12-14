// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.List;
import ${YYAndroidPackageName}.records.*;

public final class HidAccessResultCodec {
    private HidAccessResultCodec()
    {
    }
    public static HidAccessResult read(ByteBuffer b)
    {
        boolean success = GMExtWire.readBool(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        java.util.List<HidDeviceInfo> devices = GMExtWire.readList(b, bb -> HidDeviceInfoCodec.read(bb));

        return new HidAccessResult(success, error, message, devices);
    }

    public static void write(GMExtWire.IByteWriter b, HidAccessResult obj)
    {
        GMExtWire.writeBool(b, obj.success());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeList(b, obj.devices(), (bb, x) -> HidDeviceInfoCodec.write(bb, x));

    }
}