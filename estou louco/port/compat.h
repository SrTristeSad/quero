#ifndef EL_COMPAT_H
#define EL_COMPAT_H
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#ifdef _WIN32
#include <malloc.h>
#else
#include <alloca.h>
#include <strings.h>
#endif
#endif
