import { z } from 'zod/v4';

export const ForbiddenSchema = z.object({ id: z.string() });
