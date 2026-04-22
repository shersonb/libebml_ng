#ifndef EBML_NG_TYPEOF_H
#define EBML_NG_TYPEOF_H

#include <string>
#include <typeinfo>

namespace ebml {
    template<typename T>
    inline std::string typeof_name(const T* value) {
        if (value == nullptr) {
            return "<null>";
        }
        return typeid(*value).name();
    }
}

#define typeof(value) ::ebml::typeof_name(value)

#endif
