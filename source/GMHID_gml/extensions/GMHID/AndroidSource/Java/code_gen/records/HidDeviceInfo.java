// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

import java.nio.ByteBuffer;

public record HidDeviceInfo(String path, int vendor_id, int product_id, String serial_number, int release_number, String manufacturer, String product, int usage_page, int usage, int interface_number, HidBusType bus_type, boolean has_access) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 0;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        HidDeviceInfoCodec.write(b, this);
    }
}
