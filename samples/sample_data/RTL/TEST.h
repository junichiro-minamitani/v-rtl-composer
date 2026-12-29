/* SystemC sample */

#include "systemc.h"

#define WIDTH 128
#define func(a)  (a+1)

template <int size>
SC_MODULE(test) {
    sc_in_clk clk;
    sc_in<bool>	    m;
    sc_in<int>	    n;
    sc_in<unsigned int>	    o;
    sc_in<long>	    p;
    sc_in<unsigned long>	    q;
    sc_in<short>	    s;
    sc_in<sc_uint<size>>     data_in;
    sc_in<sc_int<16>>	     a,a1,a2;
    sc_in<sc_uint<24> >	     b;
    sc_in<sc_bigint<WIDTH>>    c;
    sc_in<sc_biguint<WIDTH> >  d;
    sc_in<sc_bit> e;
    sc_in<sc_bv<5> > f;
    sc_in<sc_logic> g;
    sc_in<sc_lv<func(15)>> h;
    sc_out<sc_uint<32> > i;
    sc_out<sc_logic> j;
    sc_out<sc_uint<1> > k;
    sc_inout<sc_uint<8> > l;

    void asdsads  sdfasfsd ;

    // constructor

    SC_CTOR(test) {
    }
};




