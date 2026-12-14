// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class HidDeviceInfoCodec {
    private HidDeviceInfoCodec()
    {
    }
    public static HidDeviceInfo read(ByteBuffer b)
    {
        String path = GMExtWire.readString(b);

        int vendor_id = GMExtWire.readI32(b);

        int product_id = GMExtWire.readI32(b);

        String serial_number = GMExtWire.readString(b);

        int release_number = GMExtWire.readI32(b);

        String manufacturer = GMExtWire.readString(b);

        String product = GMExtWire.readString(b);

        int usage_page = GMExtWire.readI32(b);

        int usage = GMExtWire.readI32(b);

        int interface_number = GMExtWire.readI32(b);

        HidBusType bus_type = HidBusType.from(GMExtWire.readI32(b));

        boolean has_access = GMExtWire.readBool(b);

        return new HidDeviceInfo(path, vendor_id, product_id, serial_number, release_number, manufacturer, product, usage_page, usage, interface_number, bus_type, has_access);
    }

    public static void write(GMExtWire.IByteWriter b, HidDeviceInfo obj)
    {
        GMExtWire.writeString(b, obj.path());

        GMExtWire.writeI32(b, obj.vendor_id());

        GMExtWire.writeI32(b, obj.product_id());

        GMExtWire.writeString(b, obj.serial_number());

        GMExtWire.writeI32(b, obj.release_number());

        GMExtWire.writeString(b, obj.manufacturer());

        GMExtWire.writeString(b, obj.product());

        GMExtWire.writeI32(b, obj.usage_page());

        GMExtWire.writeI32(b, obj.usage());

        GMExtWire.writeI32(b, obj.interface_number());

        GMExtWire.writeI32(b, obj.bus_type().value());

        GMExtWire.writeBool(b, obj.has_access());

    }
}