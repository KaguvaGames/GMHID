// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.Optional;
import java.util.List;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class HidEventCodec {
    private HidEventCodec()
    {
    }
    public static HidEvent read(ByteBuffer b)
    {
        HidEventType type = HidEventType.from(GMExtWire.readI32(b));

        int handle = GMExtWire.readI32(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        int report_id = GMExtWire.readI32(b);

        int size = GMExtWire.readI32(b);

        java.util.List<Double> data = GMExtWire.readList(b, bb -> GMExtWire.readF64(bb));

        java.util.Optional<HidDeviceInfo> device = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            HidDeviceInfo __opt_device = HidDeviceInfoCodec.read(b);
            device = java.util.Optional.of(__opt_device);
        }

        return new HidEvent(type, handle, error, message, report_id, size, data, device);
    }

    public static void write(GMExtWire.IByteWriter b, HidEvent obj)
    {
        GMExtWire.writeI32(b, obj.type().value());

        GMExtWire.writeI32(b, obj.handle());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeI32(b, obj.report_id());

        GMExtWire.writeI32(b, obj.size());

        GMExtWire.writeList(b, obj.data(), (bb, x) -> GMExtWire.writeF64(bb, x));

        GMExtWire.writeBool(b, obj.device() != null && obj.device().isPresent());
        if (obj.device() != null && obj.device().isPresent())
        {
            HidDeviceInfoCodec.write(b, obj.device().get());
        }

    }
}