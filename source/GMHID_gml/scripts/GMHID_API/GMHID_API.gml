// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum HidError
{
    Ok = 0,
    InvalidHandle = -1,
    InvalidArgument = -2,
    NotFound = -3,
    AccessDenied = -4,
    OpenFailed = -5,
    IoFailed = -6,
    Disconnected = -7,
    Unsupported = -8,
    Busy = -9,
    BufferTooSmall = -10,
    NotReady = -11,
    NoActivity = -100
}

enum HidBusType
{
    Unknown = 0,
    Usb = 1,
    Bluetooth = 2,
    I2c = 3,
    Spi = 4,
    Virtual = 5
}

enum HidEventType
{
    Opened = 0,
    Input = 1,
    Closed = 2,
    Error = 3,
    FeatureReport = 4,
    DeviceAdded = 5,
    DeviceRemoved = 6
}

enum HidReadMode
{
    Events = 0,
    Queue = 1
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.HidDeviceInfo}
 */
function HidDeviceInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 669249392;

    self.path = undefined;
    self.vendor_id = undefined;
    self.product_id = undefined;
    self.serial_number = undefined;
    self.release_number = undefined;
    self.manufacturer = undefined;
    self.product = undefined;
    self.usage_page = undefined;
    self.usage = undefined;
    self.interface_number = undefined;
    self.bus_type = undefined;
    self.has_access = undefined;

}

/**
 * @returns {Struct.HidEvent}
 */
function HidEvent() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1752672854;

    self.type = undefined;
    self.handle = undefined;
    self.error = undefined;
    self.message = undefined;
    self.report_id = undefined;
    self.size = undefined;
    self.data = undefined;
    self.device = undefined;

}

/**
 * @returns {Struct.HidAccessResult}
 */
function HidAccessResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2008666213;

    self.success = undefined;
    self.error = undefined;
    self.message = undefined;
    self.devices = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __HidDeviceInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.HidDeviceInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __HidDeviceInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: path, type: String
        if (!is_string(self.path)) show_error($"{_where} :: self.path expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.path));
        buffer_write(_buffer, buffer_string, self.path);

        // field: vendor_id, type: Int32
        if (!is_numeric(self.vendor_id)) show_error($"{_where} :: self.vendor_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.vendor_id);

        // field: product_id, type: Int32
        if (!is_numeric(self.product_id)) show_error($"{_where} :: self.product_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.product_id);

        // field: serial_number, type: String
        if (!is_string(self.serial_number)) show_error($"{_where} :: self.serial_number expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.serial_number));
        buffer_write(_buffer, buffer_string, self.serial_number);

        // field: release_number, type: Int32
        if (!is_numeric(self.release_number)) show_error($"{_where} :: self.release_number expected number", true);
        buffer_write(_buffer, buffer_s32, self.release_number);

        // field: manufacturer, type: String
        if (!is_string(self.manufacturer)) show_error($"{_where} :: self.manufacturer expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.manufacturer));
        buffer_write(_buffer, buffer_string, self.manufacturer);

        // field: product, type: String
        if (!is_string(self.product)) show_error($"{_where} :: self.product expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.product));
        buffer_write(_buffer, buffer_string, self.product);

        // field: usage_page, type: Int32
        if (!is_numeric(self.usage_page)) show_error($"{_where} :: self.usage_page expected number", true);
        buffer_write(_buffer, buffer_s32, self.usage_page);

        // field: usage, type: Int32
        if (!is_numeric(self.usage)) show_error($"{_where} :: self.usage expected number", true);
        buffer_write(_buffer, buffer_s32, self.usage);

        // field: interface_number, type: Int32
        if (!is_numeric(self.interface_number)) show_error($"{_where} :: self.interface_number expected number", true);
        buffer_write(_buffer, buffer_s32, self.interface_number);

        // field: bus_type, type: enum HidBusType

        if (!is_numeric(self.bus_type)) show_error($"{_where} :: self.bus_type expected number", true);
        buffer_write(_buffer, buffer_s32, self.bus_type);

        // field: has_access, type: Bool
        if (!is_bool(self.has_access)) show_error($"{_where} :: self.has_access expected bool", true);
        buffer_write(_buffer, buffer_bool, self.has_access);

    }
}

/**
 * @func __HidDeviceInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.HidDeviceInfo}
 * @ignore
 */
function __HidDeviceInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new HidDeviceInfo();
    with (_inst)
    {
        // field: path, type: String
        buffer_read(_buffer, buffer_u32);
        self.path = buffer_read(_buffer, buffer_string);

        // field: vendor_id, type: Int32
        self.vendor_id = buffer_read(_buffer, buffer_s32);

        // field: product_id, type: Int32
        self.product_id = buffer_read(_buffer, buffer_s32);

        // field: serial_number, type: String
        buffer_read(_buffer, buffer_u32);
        self.serial_number = buffer_read(_buffer, buffer_string);

        // field: release_number, type: Int32
        self.release_number = buffer_read(_buffer, buffer_s32);

        // field: manufacturer, type: String
        buffer_read(_buffer, buffer_u32);
        self.manufacturer = buffer_read(_buffer, buffer_string);

        // field: product, type: String
        buffer_read(_buffer, buffer_u32);
        self.product = buffer_read(_buffer, buffer_string);

        // field: usage_page, type: Int32
        self.usage_page = buffer_read(_buffer, buffer_s32);

        // field: usage, type: Int32
        self.usage = buffer_read(_buffer, buffer_s32);

        // field: interface_number, type: Int32
        self.interface_number = buffer_read(_buffer, buffer_s32);

        // field: bus_type, type: enum HidBusType
        self.bus_type = buffer_read(_buffer, buffer_s32);

        // field: has_access, type: Bool
        self.has_access = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __HidEvent_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.HidEvent} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __HidEvent_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum HidEventType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: handle, type: Int32
        if (!is_numeric(self.handle)) show_error($"{_where} :: self.handle expected number", true);
        buffer_write(_buffer, buffer_s32, self.handle);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: report_id, type: Int32
        if (!is_numeric(self.report_id)) show_error($"{_where} :: self.report_id expected number", true);
        buffer_write(_buffer, buffer_s32, self.report_id);

        // field: size, type: Int32
        if (!is_numeric(self.size)) show_error($"{_where} :: self.size expected number", true);
        buffer_write(_buffer, buffer_s32, self.size);

        // field: data, type: Float64[]
        if (!is_array(self.data)) show_error($"{_where} :: self.data expected array", true);
        var __length__ = array_length(self.data);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.data[_i])) show_error($"{_where} :: self.data[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.data[_i]);
        }

        // field: device, type: optional<struct HidDeviceInfo>
        if (is_undefined(self.device))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (self.device.__uid != 669249392) show_error($"{_where} :: self.device expected HidDeviceInfo", true);
            __HidDeviceInfo_encode(self.device, _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __HidEvent_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.HidEvent}
 * @ignore
 */
function __HidEvent_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new HidEvent();
    with (_inst)
    {
        // field: type, type: enum HidEventType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: handle, type: Int32
        self.handle = buffer_read(_buffer, buffer_s32);

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: report_id, type: Int32
        self.report_id = buffer_read(_buffer, buffer_s32);

        // field: size, type: Int32
        self.size = buffer_read(_buffer, buffer_s32);

        // field: data, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.data = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.data[_i] = buffer_read(_buffer, buffer_f64);
        }

        // field: device, type: optional<struct HidDeviceInfo>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.device = __HidDeviceInfo_decode(_buffer, buffer_tell(_buffer));
        }
        else
        {
            self.device = undefined;
        }

    }

    return _inst;
}

/**
 * @func __HidAccessResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.HidAccessResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __HidAccessResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: devices, type: struct HidDeviceInfo[]
        if (!is_array(self.devices)) show_error($"{_where} :: self.devices expected array", true);
        var __length__ = array_length(self.devices);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.devices[_i].__uid != 669249392) show_error($"{_where} :: self.devices[_i] expected HidDeviceInfo", true);
            __HidDeviceInfo_encode(self.devices[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __HidAccessResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.HidAccessResult}
 * @ignore
 */
function __HidAccessResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new HidAccessResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: devices, type: struct HidDeviceInfo[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.devices = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.devices[_i] = __HidDeviceInfo_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function hid_get_version (no wrapper is required)


// Skipping function hid_last_error (no wrapper is required)


// Skipping function hid_is_supported (no wrapper is required)


// Skipping function hid_shutdown (no wrapper is required)


// Skipping function hid_get_open_count (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @returns {Array[Struct.HidDeviceInfo]}
 */
function hid_enumerate(_vendor_id, _product_id)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __hid_enumerate(_vendor_id, _product_id, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = __HidDeviceInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    return __result__;
}

/**
 * @param {Function} _callback
 * @param {Real} _interval_ms
 * @returns {Real}
 */
function hid_watch(_callback, _interval_ms)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMHID_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    // param: _interval_ms, type: Int32
    if (!is_numeric(_interval_ms)) show_error($"{_GMFUNCTION_} :: _interval_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _interval_ms);

    var __return_value__ = __hid_watch(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_unwatch (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @param {Real} _usage_page
 * @param {Real} _usage
 * @param {Function} _callback
 * @returns {Real}
 */
function hid_request_access(_vendor_id, _product_id, _usage_page, _usage, _callback)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMHID_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _vendor_id, type: Int32
    if (!is_numeric(_vendor_id)) show_error($"{_GMFUNCTION_} :: _vendor_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _vendor_id);

    // param: _product_id, type: Int32
    if (!is_numeric(_product_id)) show_error($"{_GMFUNCTION_} :: _product_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _product_id);

    // param: _usage_page, type: Int32
    if (!is_numeric(_usage_page)) show_error($"{_GMFUNCTION_} :: _usage_page expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _usage_page);

    // param: _usage, type: Int32
    if (!is_numeric(_usage)) show_error($"{_GMFUNCTION_} :: _usage expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _usage);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __hid_request_access(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_has_access (no wrapper is required)


/**
 * @param {Real} _vendor_id
 * @param {Real} _product_id
 * @param {String} _serial_number
 * @param {Function} _callback
 * @returns {Real}
 */
function hid_open(_vendor_id, _product_id, _serial_number, _callback)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMHID_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _vendor_id, type: Int32
    if (!is_numeric(_vendor_id)) show_error($"{_GMFUNCTION_} :: _vendor_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _vendor_id);

    // param: _product_id, type: Int32
    if (!is_numeric(_product_id)) show_error($"{_GMFUNCTION_} :: _product_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _product_id);

    // param: _serial_number, type: String
    if (!is_string(_serial_number)) show_error($"{_GMFUNCTION_} :: _serial_number expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_serial_number));
    buffer_write(__args_buffer__, buffer_string, _serial_number);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __hid_open(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _path
 * @param {Function} _callback
 * @returns {Real}
 */
function hid_open_path(_path, _callback)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMHID_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _path, type: String
    if (!is_string(_path)) show_error($"{_GMFUNCTION_} :: _path expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_path));
    buffer_write(__args_buffer__, buffer_string, _path);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __hid_open_path(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_close (no wrapper is required)


// Skipping function hid_is_open (no wrapper is required)


/**
 * @param {Real} _handle
 * @returns {Struct.HidDeviceInfo}
 */
function hid_get_device_info(_handle)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __hid_get_device_info(_handle, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    if (buffer_read(__ret_buffer__, buffer_bool))
    {
        __result__ = __HidDeviceInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    else
    {
        __result__ = undefined;
    }
    return __result__;
}

// Skipping function hid_set_nonblocking (no wrapper is required)


/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_read(_handle, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @param {Real} _timeout_ms
 * @returns {Real}
 */
function hid_read_timeout(_handle, _buffer, _offset, _size, _timeout_ms)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    // param: _timeout_ms, type: Int32
    if (!is_numeric(_timeout_ms)) show_error($"{_GMFUNCTION_} :: _timeout_ms expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _timeout_ms);

    var __return_value__ = __hid_read_timeout(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Enum.HidReadMode} _mode
 * @param {Real} _queue_size
 * @returns {Real}
 */
function hid_read_start(_handle, _mode, _queue_size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _mode, type: enum HidReadMode

    if (!is_numeric(_mode)) show_error($"{_GMFUNCTION_} :: _mode expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _mode);

    // param: _queue_size, type: Int32
    if (!is_numeric(_queue_size)) show_error($"{_GMFUNCTION_} :: _queue_size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _queue_size);

    var __return_value__ = __hid_read_start(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_read_stop (no wrapper is required)


// Skipping function hid_get_dropped_count (no wrapper is required)


// Skipping function hid_set_input_buffers (no wrapper is required)


/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_write(_handle, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_write(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_send_output_report(_handle, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_send_output_report(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_send_feature_report(_handle, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_send_feature_report(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Real} _report_id
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_get_feature_report(_handle, _report_id, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _report_id, type: Int32
    if (!is_numeric(_report_id)) show_error($"{_GMFUNCTION_} :: _report_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _report_id);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_get_feature_report(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_request_feature_report (no wrapper is required)


/**
 * @param {Real} _handle
 * @param {Real} _report_id
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_get_input_report(_handle, _report_id, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _report_id, type: Int32
    if (!is_numeric(_report_id)) show_error($"{_GMFUNCTION_} :: _report_id expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _report_id);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_get_input_report(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _handle
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function hid_get_report_descriptor(_handle, _buffer, _offset, _size)
{
    var __available__ = __GMHID_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _handle, type: Int32
    if (!is_numeric(_handle)) show_error($"{_GMFUNCTION_} :: _handle expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _handle);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMHID_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    var __return_value__ = __hid_get_report_descriptor(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function hid_get_indexed_string (no wrapper is required)


/// @ignore
function __GMHID_get_decoders()
{
    static __decoders__ = [
        __HidDeviceInfo_decode,
        __HidEvent_decode,
        __HidAccessResult_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMHID_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMHID_invocation_handler, __GMHID_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMHID_is_available()
{
    static __available__ = extension_exists("GMHID");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export HidError, HidBusType, HidEventType, HidReadMode, HidDeviceInfo, HidEvent, HidAccessResult, hid_enumerate, hid_watch, hid_request_access, hid_open, hid_open_path, hid_get_device_info, hid_read, hid_read_timeout, hid_read_start, hid_write, hid_send_output_report, hid_send_feature_report, hid_get_feature_report, hid_get_input_report, hid_get_report_descriptor
