package packet_type_package;
    typedef struct packed {
        logic real_data;
        // Fix later
        logic [8-1:0] addr;
    } register_packet_t;
endpackage : packet_type_package
