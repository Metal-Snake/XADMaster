/*
 * XADZstandardHandle.m
 *
 * Copyright (c) 2017-present, MacPaw Inc. All rights reserved.
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
 * MA 02110-1301  USA
 */
#import "XADZstandardHandle.h"
#import "XADException.h"

#include "zstd/zstd.h"
#include "zstd/zstd_errors.h"

// The largest window a frame may ask for. Files made with "zstd --ultra --long=31" need 2 GB,
// which the decoder only accepts when it is told to. A 32 bit process cannot hold that much.
#define MaximumWindowLog (sizeof(size_t)>4?31:27)

@implementation XADZstandardHandle

-(id)initWithHandle:(CSHandle *)handle
{
	return [self initWithHandle:handle length:CSHandleMaxLength];
}

-(id)initWithHandle:(CSHandle *)handle length:(off_t)length
{
	if((self=[super initWithParentHandle:handle length:length]))
	{
		startoffs=[parent offsetInFile];

		context=ZSTD_createDCtx();
		if(!context)
		{
			[self release];
			[XADException raiseOutOfMemoryException];
		}
		ZSTD_DCtx_setParameter(context,ZSTD_d_windowLogMax,MaximumWindowLog);
	}
	return self;
}

-(void)dealloc
{
	ZSTD_freeDCtx(context);
	[super dealloc];
}

-(void)resetStream
{
	[parent seekToFileOffset:startoffs];
	ZSTD_DCtx_reset(context,ZSTD_reset_session_only);
	framefinished=NO;
	inposition=insize=0;
}

-(int)streamAtMost:(int)num toBuffer:(void *)buffer
{
	ZSTD_outBuffer output={buffer,num,0};

	while(output.pos<output.size)
	{
		BOOL inputended=NO;
		if(inposition==insize)
		{
			inposition=0;
			insize=[parent readAtMost:sizeof(inbuffer) toBuffer:inbuffer];
			inputended=insize==0;

			// The file may only end between two frames.
			if(inputended&&framefinished)
			{
				[self endStream];
				break;
			}
		}

		// Even without new input the decoder may still hold data that did not fit into the
		// last buffer.
		size_t outputbefore=output.pos;
		ZSTD_inBuffer input={inbuffer,insize,inposition};
		size_t result=ZSTD_decompressStream(context,&output,&input);
		inposition=input.pos;

		if(ZSTD_isError(result))
		{
			switch(ZSTD_getErrorCode(result))
			{
				case ZSTD_error_memory_allocation: [XADException raiseOutOfMemoryException];
				case ZSTD_error_checksum_wrong: [XADException raiseChecksumException];
				default: [XADException raiseDecrunchException];
			}
		}

		framefinished=result==0;
		if(inputended&&!framefinished&&output.pos==outputbefore) [parent _raiseEOF];
	}

	return (int)output.pos;
}

@end
