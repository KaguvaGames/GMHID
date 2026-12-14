/**
 * @function_partial hid_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial hid_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial hid_is_supported
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial hid_shutdown
 * @function_end
 */

/**
 * @function_partial hid_get_open_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_enumerate
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @returns {Array[Struct.HidDeviceInfo]}
 * @function_end
 */

/**
 * @function_partial hid_watch
 * @param {Function} callback
 * @param {Real} interval_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_unwatch
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_request_access
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @param {Real} usage_page
 * @param {Real} usage
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_has_access
 * @param {String} path
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial hid_open
 * @param {Real} vendor_id
 * @param {Real} product_id
 * @param {String} serial_number
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_open_path
 * @param {String} path
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_close
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_is_open
 * @param {Real} handle
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial hid_get_device_info
 * @param {Real} handle
 * @returns {Struct.HidDeviceInfo}
 * @function_end
 */

/**
 * @function_partial hid_set_nonblocking
 * @param {Real} handle
 * @param {Bool} nonblocking
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_read
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_read_timeout
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @param {Real} timeout_ms
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_read_start
 * @param {Real} handle
 * @param {Enum.HidReadMode} mode
 * @param {Real} queue_size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_read_stop
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_get_dropped_count
 * @param {Real} handle
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_set_input_buffers
 * @param {Real} handle
 * @param {Real} count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_write
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_send_output_report
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_send_feature_report
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_get_feature_report
 * @param {Real} handle
 * @param {Real} report_id
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_request_feature_report
 * @param {Real} handle
 * @param {Real} report_id
 * @param {Real} max_size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_get_input_report
 * @param {Real} handle
 * @param {Real} report_id
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_get_report_descriptor
 * @param {Real} handle
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial hid_get_indexed_string
 * @param {Real} handle
 * @param {Real} index
 * @returns {String}
 * @function_end
 */

/**
 * @struct_partial HidDeviceInfo
 * @member {String} path
 * @member {Real} vendor_id
 * @member {Real} product_id
 * @member {String} serial_number
 * @member {Real} release_number
 * @member {String} manufacturer
 * @member {String} product
 * @member {Real} usage_page
 * @member {Real} usage
 * @member {Real} interface_number
 * @member {Enum.HidBusType} bus_type
 * @member {Bool} has_access
 * @struct_end
 */

/**
 * @struct_partial HidEvent
 * @member {Enum.HidEventType} type
 * @member {Real} handle
 * @member {Real} error
 * @member {String} message
 * @member {Real} report_id
 * @member {Real} size
 * @member {Array[Real]} data
 * @member {Struct.HidDeviceInfo} [device]
 * @struct_end
 */

/**
 * @struct_partial HidAccessResult
 * @member {Bool} success
 * @member {Real} error
 * @member {String} message
 * @member {Array[Struct.HidDeviceInfo]} devices
 * @struct_end
 */

/**
 * @enum_partial HidError
 * @member Ok
 * @member InvalidHandle
 * @member InvalidArgument
 * @member NotFound
 * @member AccessDenied
 * @member OpenFailed
 * @member IoFailed
 * @member Disconnected
 * @member Unsupported
 * @member Busy
 * @member BufferTooSmall
 * @member NotReady
 * @member NoActivity
 * @enum_end
 */

/**
 * @enum_partial HidBusType
 * @member Unknown
 * @member Usb
 * @member Bluetooth
 * @member I2c
 * @member Spi
 * @member Virtual
 * @enum_end
 */

/**
 * @enum_partial HidEventType
 * @member Opened
 * @member Input
 * @member Closed
 * @member Error
 * @member FeatureReport
 * @member DeviceAdded
 * @member DeviceRemoved
 * @enum_end
 */

/**
 * @enum_partial HidReadMode
 * @member Events
 * @member Queue
 * @enum_end
 */

