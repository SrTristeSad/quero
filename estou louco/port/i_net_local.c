/* Single-player platform network implementation; original game logic retained. GPL-2.0. */
#include <stdlib.h>
#include "doomdef.h"
#include "doomstat.h"
#include "d_net.h"
#include "i_net.h"
#include "i_system.h"
#include "m_argv.h"
void I_InitNetwork(void) {
    if(M_CheckParm("-net")) I_Error("Network multiplayer is not supported by this build");
    doomcom=calloc(1,sizeof(*doomcom));
    if(!doomcom) I_Error("Out of memory");
    netgame=false;
    doomcom->id=DOOMCOM_ID;
    doomcom->ticdup=1;
    doomcom->numplayers=doomcom->numnodes=1;
    doomcom->consoleplayer=0;
}
void I_NetCmd(void) { if(doomcom) doomcom->remotenode=-1; }
