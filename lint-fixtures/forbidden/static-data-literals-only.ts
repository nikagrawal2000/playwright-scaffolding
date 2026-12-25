import { faker } from '@faker-js/faker';

export const FORBIDDEN_VALUES = [faker.internet.email()] as const;
