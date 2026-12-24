/*
 * XADZipShrinkHandle.m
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
#import "XADZipShrinkHandle.h"
#import "XADException.h"

#define ControlSymbol 256
#define FirstFreeSymbol 257

#define NoParent -1 // a single byte
#define FreeSymbol -2

@implementation XADZipShrinkHandle

-(id)initWithHandle:(CSHandle *)handle length:(off_t)length
{
	return [super initWithInputBufferForHandle:handle length:length];
}

-(void)resetByteStream
{
	for(int i=0;i<ShrinkTableSize;i++)
	{
		parents[i]=i<ControlSymbol?NoParent:FreeSymbol;
		lastbytes[i]=i;
	}

	symbolsize=9;
	prevsymbol=-1;
	nextfree=FirstFreeSymbol;
	currbyte=0;
}

// Frees all symbols that no other symbol continues.
-(void)clearLeaves
{
	BOOL isparent[ShrinkTableSize]={NO};
	for(int i=FirstFreeSymbol;i<ShrinkTableSize;i++) if(parents[i]>=0) isparent[parents[i]]=YES;
	for(int i=FirstFreeSymbol;i<ShrinkTableSize;i++) if(!isparent[i]) parents[i]=FreeSymbol;

	nextfree=FirstFreeSymbol;
}

// Writes the bytes of a symbol to the buffer, the last one first, and returns their number.
-(int)outputSymbol:(int)symbol
{
	int length=0;
	while(symbol>=0)
	{
		// The previous symbol may have been cleared and used again since, which can lead to
		// symbols that continue themselves. No valid file refers to these.
		if(parents[symbol]==FreeSymbol||length>=ShrinkTableSize) [XADException raiseDecrunchException];

		buffer[length++]=lastbytes[symbol];
		symbol=parents[symbol];
	}
	return length;
}

-(uint8_t)produceByteAtOffset:(off_t)pos
{
	if(!currbyte)
	{
		int symbol;
		for(;;)
		{
			symbol=CSInputNextBitStringLE(input,symbolsize);
			if(symbol!=ControlSymbol) break;

			int command=CSInputNextBitStringLE(input,symbolsize);
			if(command==1)
			{
				symbolsize++;
				if(symbolsize>13) [XADException raiseDecrunchException];
			}
			else if(command==2) [self clearLeaves];
		}

		if(prevsymbol>=0)
		{
			while(nextfree<ShrinkTableSize&&parents[nextfree]!=FreeSymbol) nextfree++;

			// The next free symbol is the previous one and the first byte of this one. There is
			// none when the table is full, until it is cleared.
			if(nextfree<ShrinkTableSize)
			{
				// Set the parent first: this symbol can be the new one, or continue it. Its first
				// byte is that of the previous symbol then, and does not depend on lastbytes.
				parents[nextfree]=prevsymbol;
				int length=[self outputSymbol:symbol];
				lastbytes[nextfree]=buffer[length-1];
			}
		}

		currbyte=[self outputSymbol:symbol];
		prevsymbol=symbol;
	}

	return buffer[--currbyte];
}

@end
