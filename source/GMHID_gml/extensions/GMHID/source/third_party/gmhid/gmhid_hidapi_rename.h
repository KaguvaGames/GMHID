// GMHID: hidapi is built inside the extension with every public symbol renamed hid_* -> gmhidapi_*.
// The extension's own GML-facing functions are also called hid_* (hid_open, hid_read...), so hidapi's C
// functions get another name. Include this before hidapi.h (the hidapi sources get it from the gmhidapi_*.c wrappers).
#pragma once
#define hid_close                                    gmhidapi_close
#define hid_darwin_get_location_id                   gmhidapi_darwin_get_location_id
#define hid_darwin_get_open_exclusive                gmhidapi_darwin_get_open_exclusive
#define hid_darwin_is_device_open_exclusive          gmhidapi_darwin_is_device_open_exclusive
#define hid_darwin_set_open_exclusive                gmhidapi_darwin_set_open_exclusive
#define hid_enumerate                                gmhidapi_enumerate
#define hid_error                                    gmhidapi_error
#define hid_exit                                     gmhidapi_exit
#define hid_free_enumeration                         gmhidapi_free_enumeration
#define hid_get_device_info                          gmhidapi_get_device_info
#define hid_get_feature_report                       gmhidapi_get_feature_report
#define hid_get_indexed_string                       gmhidapi_get_indexed_string
#define hid_get_input_report                         gmhidapi_get_input_report
#define hid_get_manufacturer_string                  gmhidapi_get_manufacturer_string
#define hid_get_product_string                       gmhidapi_get_product_string
#define hid_get_report_descriptor                    gmhidapi_get_report_descriptor
#define hid_get_serial_number_string                 gmhidapi_get_serial_number_string
#define hid_init                                     gmhidapi_init
#define hid_is_read_interrupted                      gmhidapi_is_read_interrupted
#define hid_open                                     gmhidapi_open
#define hid_open_path                                gmhidapi_open_path
#define hid_read                                     gmhidapi_read
#define hid_read_clear_interrupt                     gmhidapi_read_clear_interrupt
#define hid_read_error                               gmhidapi_read_error
#define hid_read_interrupt                           gmhidapi_read_interrupt
#define hid_read_timeout                             gmhidapi_read_timeout
#define hid_send_feature_report                      gmhidapi_send_feature_report
#define hid_send_output_report                       gmhidapi_send_output_report
#define hid_set_nonblocking                          gmhidapi_set_nonblocking
#define hid_set_num_input_buffers                    gmhidapi_set_num_input_buffers
#define hid_version                                  gmhidapi_version
#define hid_version_str                              gmhidapi_version_str
#define hid_winapi_descriptor_reconstruct_pp_data    gmhidapi_winapi_descriptor_reconstruct_pp_data
#define hid_winapi_get_container_id                  gmhidapi_winapi_get_container_id
#define hid_winapi_set_write_timeout                 gmhidapi_winapi_set_write_timeout
#define hid_write                                    gmhidapi_write
