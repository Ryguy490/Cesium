# Copyright 2015-2026 Matt "MateoConLechuga" Waltz
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# 1. Redistributions of source code must retain the above copyright notice,
#    this list of conditions and the following disclaimer.
#
# 2. Redistributions in binary form must reproduce the above copyright notice,
#    this list of conditions and the following disclaimer in the documentation
#    and/or other materials provided with the distribution.
#
# 3. Neither the name of the copyright holder nor the names of its contributors
#    may be used to endorse or promote products derived from this software
#    without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
# LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

languages = english french dutch italian turkish

ifeq (release,$(filter release,$(MAKECMDGOALS)))
compress = zx0
endif

all: $(languages)

$(languages):
	mkdir -p build
	fasmg  -i 'language := "$@"' cesium.asm build/hub_$@.8xp
ifneq ($(compress),)
	convbin -k 8xp-compressed -e $(compress) -u -n HUB -j 8x -i build/hub_$@.8xp -o build/hub_$@.$(compress).8xp
endif

hybrid:
	mkdir -p build/hybrid
	python3 hybrid/extract_hub.py Hub_CE_5.4.0.0034.8ek --out-dir build/hybrid
	fasmg -i 'language := "english"' hybrid/cesium_hybrid.asm build/hybrid/hub_hybrid.8xp
	python3 hybrid/verify_hybrid.py build/hybrid/hub_hybrid.8xp build/hybrid/hub_payload.bin build/hybrid/hub_relocations.json
	convbin -k 8xp-compressed -e zx0 -u -n HUBI -j 8x -i build/hybrid/hub_hybrid.8xp -o build/hybrid/hub_hybrid.zx0.8xp

clean:
	rm -rf build

release: | clean all
	mkdir -p build/hub
	cp $(addsuffix .$(compress).8xp,$(addprefix build/hub_,$(languages))) build/hub
	cp readme.md build/hub/readme.md
	cp creating_icons.md build/hub/creating_icons.md
	cd build && zip -r9 hub.zip hub

.PHONY: all clean release hybrid $(languages)
