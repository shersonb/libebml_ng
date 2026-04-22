#include <cstdint>
#include <sstream>
#include <string>

#include "libebml_ng/exceptions.h"
#include "libebml_ng/parsing/string.h"

namespace {
std::string g_last_result = R"({"status":"uninitialized"})";

std::string escape_json(const std::string& input) {
    std::ostringstream out;
    for (const char c : input) {
        switch (c) {
            case '\\': out << "\\\\"; break;
            case '"': out << "\\\""; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (static_cast<unsigned char>(c) < 0x20) {
                    out << "\\u"
                        << std::hex << std::uppercase
                        << static_cast<int>(static_cast<unsigned char>(c));
                } else {
                    out << c;
                }
        }
    }
    return out.str();
}
}  // namespace

extern "C" {
int ebml_parser_init() {
    g_last_result = R"({"status":"ok","message":"parser initialized"})";
    return 0;
}

const char* parse_ebml(const uint8_t* data, int length) {
    if (data == nullptr || length <= 0) {
        g_last_result = R"({"status":"error","error":"input buffer is empty"})";
        return g_last_result.c_str();
    }

    try {
        const char* raw = reinterpret_cast<const char*>(data);
        ebml::parseString::iterator it(raw, static_cast<size_t>(length));

        std::ostringstream json;
        json << "{\"status\":\"ok\",\"input_length\":" << length << ",\"elements\":[";

        bool first = true;
        while (!it.atEnd()) {
            const ebml::parseString elem = *it;
            if (!first) {
                json << ',';
            }
            first = false;

            json << "{"
                 << "\"id\":" << elem.ebmlID << ','
                 << "\"id_width\":" << static_cast<int>(elem.ebmlIDWidth) << ','
                 << "\"size\":" << elem.dataSize << ','
                 << "\"size_width\":" << static_cast<int>(elem.sizeWidth) << ','
                 << "\"offset\":" << elem.offset << "}";

            ++it;
        }

        json << "]}";
        g_last_result = json.str();
    } catch (const ebml::stopIteration&) {
        g_last_result = R"({"status":"ok","input_length":0,"elements":[]})";
    } catch (const std::exception& e) {
        g_last_result = std::string("{\"status\":\"error\",\"error\":\"") +
                        escape_json(e.what()) + "\"}";
    }

    return g_last_result.c_str();
}
}
