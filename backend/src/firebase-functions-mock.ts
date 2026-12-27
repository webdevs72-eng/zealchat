/**
 * Mock firebase-functions module
 * Provides types and minimal implementation for callable functions
 * This allows existing onCall functions to compile without firebase-functions dependency
 */

export namespace https {
  export interface CallableContext {
    auth?: {
      uid: string;
      token: any;
    };
    rawRequest?: any;
  }

  export class HttpsError extends Error {
    constructor(
      public code: string,
      public message: string,
      public details?: any
    ) {
      super(message);
      this.name = 'HttpsError';
    }
  }

  export interface CallableFunction {
    (data: any, context: CallableContext): Promise<any>;
  }

  export function onCall(handler: CallableFunction): CallableFunction {
    return handler;
  }
}

export namespace firestore {
  export interface DocumentSnapshot {
    exists: boolean;
    data(): any;
    ref: any;
  }

  export interface Change<T> {
    before: T;
    after: T;
  }

  export interface EventContext {
    eventId: string;
    timestamp: string;
    eventType: string;
    resource: string;
    params: { [key: string]: any };
  }

  export interface TriggerHandler {
    handler: Function;
  }

  export function document(path: string) {
    return {
      onCreate: (handler: Function): TriggerHandler => ({ handler }),
      onUpdate: (handler: Function): TriggerHandler => ({ handler }),
      onDelete: (handler: Function): TriggerHandler => ({ handler }),
      onWrite: (handler: Function): TriggerHandler => ({ handler }),
    };
  }
}

export namespace pubsub {
  export interface ScheduleBuilder {
    onRun(handler: (context: any) => Promise<any>): any;
  }

  export function schedule(schedule: string): ScheduleBuilder {
    return {
      onRun: (handler: Function) => handler,
    };
  }
}

export namespace database {
  export interface DataSnapshot {
    exists(): boolean;
    val(): any;
    ref: any;
  }

  export interface Change {
    before: DataSnapshot;
    after: DataSnapshot;
  }

  export function ref(path: string) {
    return {
      onCreate: (handler: Function) => handler,
      onUpdate: (handler: Function) => handler,
      onDelete: (handler: Function) => handler,
      onWrite: (handler: Function) => handler,
    };
  }
}

export namespace logger {
  export function log(...args: any[]) {
    console.log('[Firebase Functions Mock]', ...args);
  }

  export function info(...args: any[]) {
    console.info('[Firebase Functions Mock]', ...args);
  }

  export function warn(...args: any[]) {
    console.warn('[Firebase Functions Mock]', ...args);
  }

  export function error(...args: any[]) {
    console.error('[Firebase Functions Mock]', ...args);
  }
}

// Runtime configuration (memory, timeout, etc.)
export function runWith(options: any) {
  return {
    https: {
      onCall: https.onCall,
    },
  };
}

// Default export for star imports
const functions = {
  https,
  firestore,
  pubsub,
  database,
  logger,
  runWith,
};

export default functions;
