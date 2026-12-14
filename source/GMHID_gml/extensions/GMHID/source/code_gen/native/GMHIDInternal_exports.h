// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMHID_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMHID_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__hid_get_version();
GMEXPORT char* __EXT_NATIVE__hid_last_error();
GMEXPORT double __EXT_NATIVE__hid_is_supported();
GMEXPORT double __EXT_NATIVE__hid_shutdown();
GMEXPORT double __EXT_NATIVE__hid_get_open_count();
GMEXPORT double __EXT_NATIVE__hid_enumerate(double vendor_id, double product_id, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_watch(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_unwatch();
GMEXPORT double __EXT_NATIVE__hid_request_access(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_has_access(char* path);
GMEXPORT double __EXT_NATIVE__hid_open(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_open_path(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_close(double handle);
GMEXPORT double __EXT_NATIVE__hid_is_open(double handle);
GMEXPORT double __EXT_NATIVE__hid_get_device_info(double handle, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_set_nonblocking(double handle, double nonblocking);
GMEXPORT double __EXT_NATIVE__hid_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_read_timeout(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_read_start(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_read_stop(double handle);
GMEXPORT double __EXT_NATIVE__hid_get_dropped_count(double handle);
GMEXPORT double __EXT_NATIVE__hid_set_input_buffers(double handle, double count);
GMEXPORT double __EXT_NATIVE__hid_write(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_send_output_report(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_send_feature_report(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_get_feature_report(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_request_feature_report(double handle, double report_id, double max_size);
GMEXPORT double __EXT_NATIVE__hid_get_input_report(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__hid_get_report_descriptor(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT char* __EXT_NATIVE__hid_get_indexed_string(double handle, double index);

